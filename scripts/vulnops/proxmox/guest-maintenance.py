#!/usr/bin/python3

import argparse
import base64
from pathlib import Path
import fcntl
import json
import logging
import subprocess
import time

PROFILES = {
    105: {
        "name": "ubuntu-web01",
        "mode": "ubuntu",
        "services": [
            "nginx",
            "wazuh-agent",
            "patchmon-agent",
            "qemu-guest-agent"
        ]
    },
    107: {
        "name": "kali01",
        "mode": "kali",
        "services": [
            "qemu-guest-agent"
        ]
    }
}

PROFILES.update({
    103: {"name": "WIN11-01", "mode": "windows"},
    104: {"name": "WIN11-02", "mode": "windows"}
})

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s"
)

PATCH_COMMAND = r"""
set -euo pipefail

mode="$1"
export DEBIAN_FRONTEND=noninteractive

case "$mode" in
    ubuntu|kali) ;;
    *) exit 1 ;;
esac

exec 9>/run/lock/guest-os-patch.lock
flock -n 9 || exit 1

log=/var/log/homelab-guest-patch.log
umask 077
touch "$log"

offset=$(stat -c %s "$log")
reboot=NO

finish() {
    rc=$?

    tail -c "+$((offset + 1))" "$log" |
        tail -c 8192 || true

    if [[ "$rc" == "0" ]]; then
        printf '\nREBOOT_REQUIRED=%s\n' "$reboot"
    fi

    exit "$rc"
}

trap finish EXIT

{
    date -Is

    before=$(dpkg-query -W | LC_ALL=C sort | sha256sum)

    apt-get update --error-on=any

    if [[ "$mode" == "kali" ]]; then

        apt-get \
            -o DPkg::Lock::Timeout=300 \
            -o Dpkg::Options::="--force-confold" \
            --no-remove \
            dist-upgrade -y

    else

        apt-get \
            -o DPkg::Lock::Timeout=300 \
            -o Dpkg::Options::="--force-confold" \
            --no-remove \
            upgrade -y --with-new-pkgs

    fi

    apt-get check

    audit=$(dpkg --audit)

    if [[ -n "$audit" ]]; then
        echo "$audit"
        exit 1
    fi

    after=$(dpkg-query -W | LC_ALL=C sort | sha256sum)

    if [[ -f /run/reboot-required ]]; then
        reboot=YES
    fi

    if [[ "$mode" == "kali" && "$before" != "$after" ]]; then
        reboot=YES
    fi

} >> "$log" 2>&1
"""

HEALTH_COMMAND = r"""
set -e

systemctl is-system-running

for service in "$@"; do
    systemctl is-active "$service"
done

failed=$(systemctl list-units \
    --state=failed --no-legend --plain --no-pager)

if [[ -n "$failed" ]]; then
    echo "$failed"
    exit 1
fi

audit=$(dpkg --audit)

if [[ -n "$audit" ]]; then
    echo "$audit"
    exit 1
fi

echo "HEALTH_CHECK_PASSED"
"""


def qm(*args, timeout=30):
    result = subprocess.run(
        ["qm", *map(str, args)],
        capture_output=True,
        text=True,
        timeout=timeout
    )

    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip())

    return result.stdout.strip()


def guest(vmid, *command, timeout=2700, allowed_exitcodes=(0,), return_exitcode=False):
    result = json.loads(
        qm("guest", "exec", vmid,
           "--synchronous", 0, "--", *command)
    )

    pid = result["pid"]
    deadline = time.monotonic() + timeout
    next_report = time.monotonic() + 60

    while time.monotonic() < deadline:
        status = json.loads(
            qm("guest", "exec-status", vmid, pid)
        )

        if status.get("exited") == 1:
            output = status.get("out-data", "")
            errors = status.get("err-data", "")

            if output:
                logging.info(output.strip())

            if errors:
                logging.info(errors.strip())

            if status.get("exitcode") not in allowed_exitcodes:
                raise RuntimeError(
                    f"VM {vmid}: Guest exitcode "
                    f"{status.get('exitcode')}"
                )

            if status.get("out-truncated") or status.get("err-truncated"):
                raise RuntimeError("Guest output was truncated")

            return (output.strip(), status["exitcode"]) if return_exitcode else output.strip()

        if status.get("exited") != 0:
            raise RuntimeError("Invalid guest process state")

        if time.monotonic() >= next_report:
            logging.info("VM %s: Guest process %s still running", vmid, pid)
            next_report = time.monotonic() + 60

        time.sleep(3)

    raise TimeoutError(
        f"VM {vmid}: Guest process {pid} timed out"
    )


def wait_for_boot(vmid, previous_boot_id=None):
    deadline = time.monotonic() + 180

    while time.monotonic() < deadline:
        try:
            qm("agent", vmid, "ping", timeout=10)

            boot_id = guest(
                vmid,
                "/usr/bin/cat",
                "/proc/sys/kernel/random/boot_id",
                timeout=15
            )

            if boot_id and boot_id != previous_boot_id:
                return boot_id

        except (RuntimeError, TimeoutError,
                subprocess.TimeoutExpired):
            pass

        time.sleep(5)

    raise TimeoutError(f"VM {vmid}: Guest not ready")


def health_check(vmid, profile):
    deadline = time.monotonic() + 120

    while time.monotonic() < deadline:
        try:
            guest(
                vmid,
                "/bin/bash", "-c",
                HEALTH_COMMAND,
                "health-check",
                *profile["services"],
                timeout=30
            )

            return

        except (RuntimeError, TimeoutError,
                subprocess.TimeoutExpired):
            time.sleep(5)

    raise RuntimeError(f"VM {vmid}: Health check failed")


def windows_exec(vmid, script, **kwargs):

    script = '$ProgressPreference = "SilentlyContinue"\n' + script

    encoded = base64.b64encode(
        script.encode("utf-16le")
    ).decode()

    return guest(
        vmid,
        "powershell.exe",
        "-NoProfile",
        "-NonInteractive",
        "-EncodedCommand",
        encoded,
        **kwargs
    )


def wait_windows_boot(vmid, previous=None):

    deadline = time.monotonic() + 900

    while time.monotonic() < deadline:
        try:
            qm("agent", vmid, "ping", timeout=10)

            boot_id = windows_exec(
                vmid,
                "$ErrorActionPreference='Stop'; "
                "(Get-CimInstance Win32_OperatingSystem)."
                "LastBootUpTime.ToUniversalTime().Ticks",
                timeout=30
            )

            if boot_id.isdigit() and boot_id != previous:
                return boot_id

        except (RuntimeError, TimeoutError,
                subprocess.TimeoutExpired):
            pass

        time.sleep(10)

    raise TimeoutError("Windows boot validation failed")


def windows_health(vmid, profile):

    command = r"""
$ErrorActionPreference = "Stop"

if ($env:COMPUTERNAME -ne "__EXPECTED__") {
    throw "Unexpected workstation identity"
}

$Computer = Get-CimInstance Win32_ComputerSystem

if (-not $Computer.PartOfDomain -or
    $Computer.Domain -ne "ad.kcprojects.test") {
    throw "Unexpected domain membership"
}

if (-not (Test-ComputerSecureChannel)) {
    throw "Domain secure channel failed"
}

foreach ($Name in @("QEMU-GA", "WinDefend")) {
    if ((Get-Service $Name).Status -ne "Running") {
        throw "Required service unavailable: $Name"
    }
}

$Volume = Get-Volume -DriveLetter C

if ($Volume.HealthStatus -ne "Healthy" -or
    $Volume.SizeRemaining -lt 15GB) {
    throw "Disk healthcheck failed"
}

$Session = New-Object -ComObject Microsoft.Update.Session
if ($Session.CreateUpdateInstaller().IsBusy) {
    throw "Windows Update installation active"
}

if ((New-Object -ComObject Microsoft.Update.SystemInfo).RebootRequired) {
    throw "Pending reboot detected"
}

Write-Output "HEALTH_CHECK_PASSED"
""".replace("__EXPECTED__", profile["name"])

    deadline = time.monotonic() + 300

    while time.monotonic() < deadline:
        try:
            output = windows_exec(vmid, command, timeout=60)

            if "HEALTH_CHECK_PASSED" in output.splitlines():
                return

        except (RuntimeError, TimeoutError,
                subprocess.TimeoutExpired):
            pass

        time.sleep(10)

    raise RuntimeError("Windows healthcheck failed")


def run_windows_patch(vmid, profile, mode):

    script = Path(
        "/usr/local/sbin/windows-guest-patch.ps1"
    ).read_text()

    command = (
        "& {\n" + script + "\n} -Mode "
        + mode + " -ExpectedComputer " + profile["name"]
    )

    return windows_exec(
        vmid,
        command,
        timeout=7200,
        allowed_exitcodes=(0, 3010),
        return_exitcode=True
    )


def shutdown_windows(vmid):

    qm(
        "shutdown", vmid,
        "--timeout", 600,
        "--forceStop", 0,
        timeout=630
    )

    if qm("status", vmid) != "status: stopped":
        raise RuntimeError("Windows shutdown verification failed")


def maintain_windows(vmid, profile, test_reboot=False):

    name = profile["name"]

    if f"name: {name}" not in qm("config", vmid).splitlines():
        raise RuntimeError("Unexpected VM identity")

    status = qm("status", vmid)

    if status == "status: running":
        logging.warning("%s already running. Skipping.", name)
        return

    if status != "status: stopped":
        raise RuntimeError("Unexpected VM status")

    logging.info("=== Starting Windows maintenance: %s ===", name)

    qm("start", vmid, timeout=120)

    boot_id = wait_windows_boot(vmid)
    windows_health(vmid, profile)

    logging.info("Starting Windows patch installation")

    output, code = run_windows_patch(vmid, profile, "Install")

    if code == 3010 or test_reboot:
        logging.info("Controlled shutdown/start cycle: %s", name)

        shutdown_windows(vmid)
        qm("start", vmid, timeout=120)

        wait_windows_boot(vmid, previous=boot_id)

        logging.info("Waiting for Windows post-reboot stabilization")
        time.sleep(60)
        wait_windows_boot(vmid)

    windows_health(vmid, profile)

    logging.info("Starting post-patch audit")

    output, code = run_windows_patch(vmid, profile, "Audit")

    remaining = [
        line.split(":", 1)[1].strip()
        for line in output.splitlines()
        if line.startswith("Approved updates:")
    ]

    if code != 0 or remaining != ["0"]:
        raise RuntimeError("Post-patch audit requires review")

    logging.info("Graceful shutdown: %s", name)

    shutdown_windows(vmid)

    logging.info("Windows maintenance completed: %s", name)


def maintain_vm(vmid, profile, test_reboot=False):

    if profile["mode"] == "windows":
        maintain_windows(vmid, profile, test_reboot)
        return
    name = profile["name"]

    config = qm("config", vmid)

    if f"name: {name}" not in config.splitlines():
        raise RuntimeError("Unexpected VM identity")

    status = qm("status", vmid)

    if status == "status: running":
        logging.warning("%s already running. Skipping.", name)
        return

    if status != "status: stopped":
        raise RuntimeError(f"Unexpected VM status: {status}")

    logging.info("=== Starting maintenance: %s ===", name)

    qm("start", vmid, timeout=120)

    boot_id = wait_for_boot(vmid)

    health_check(vmid, profile)

    logging.info("Starting package maintenance: %s", name)

    result = guest(
        vmid,
        "/bin/bash", "-c",
        PATCH_COMMAND,
        "patch",
        profile["mode"]
    )

    reboot_status = result.splitlines()[-1]

    if reboot_status not in (
        "REBOOT_REQUIRED=YES",
        "REBOOT_REQUIRED=NO"
    ):
        raise RuntimeError("Unknown reboot status")

    if reboot_status == "REBOOT_REQUIRED=YES" or test_reboot:

        logging.info("Rebooting %s", name)

        guest(
            vmid,
            "/usr/bin/systemd-run",
            "--on-active=5s",
            "--timer-property=AccuracySec=1s",
            "--unit=guest-os-patch-reboot",
            "/usr/bin/systemctl",
            "--no-block",
            "reboot",
            timeout=30
        )

        wait_for_boot(vmid, previous_boot_id=boot_id)

    health_check(vmid, profile)

    logging.info("Graceful shutdown: %s", name)

    qm(
        "shutdown", vmid,
        "--timeout", 120,
        "--forceStop", 0,
        timeout=150
    )

    if qm("status", vmid) != "status: stopped":
        raise RuntimeError("Shutdown verification failed")

    logging.info("Maintenance completed: %s", name)


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--vm",
        type=int,
        choices=PROFILES
    )

    parser.add_argument(
        "--test-reboot",
        action="store_true"
    )

    args = parser.parse_args()

    targets = [args.vm] if args.vm else [105, 107, 103, 104]

    for vmid in targets:
        maintain_vm(
            vmid,
            PROFILES[vmid],
            args.test_reboot
        )

    logging.info("Maintenance cycle completed successfully")


if __name__ == "__main__":
    try:
        with open("/run/lock/guest-maintenance.lock", "w") as lock:

            fcntl.flock(
                lock,
                fcntl.LOCK_EX | fcntl.LOCK_NB
            )

            main()

    except Exception as error:
        logging.error("Maintenance aborted: %s", error)
        logging.error("No forced shutdown will be performed.")
        raise SystemExit(1)
