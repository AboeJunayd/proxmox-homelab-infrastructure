#!/bin/bash

set -Eeuo pipefail

export LC_ALL=C
export DEBIAN_FRONTEND=noninteractive

LOGFILE="/var/log/homelab-maintenance.log"
LOCKFILE="/run/lock/homelab-maintenance.flock"

[[ $EUID -eq 0 ]] || exit 1

if [[ ${HOMELAB_LOCK_HELD:-0} != 1 ]]; then
    exec flock --verbose --nonblock --close "$LOCKFILE" \
        env HOMELAB_LOCK_HELD=1 /bin/bash "$0" "$@"
fi

unset HOMELAB_LOCK_HELD

exec > >(tee -a "$LOGFILE") 2>&1

die() {
    echo "[ERROR] $*"
    exit 1
}

trap 'echo "[ERROR] Failure at line $LINENO"' ERR

healthcheck() {
    echo "========== HEALTH CHECK =========="

    pveversion
    uname -r
    df -h / /boot

    for service in pveproxy pvedaemon pvestatd pve-cluster; do
        systemctl is-active --quiet "$service" \
            || die "$service is not active."
        echo "[OK] $service"
    done

    pvesm status
    systemctl --failed --no-pager
}

verify_stopped() {
    local vms containers rc=0

    vms=$(qm list) || return 1
    containers=$(pct list) || return 1

    echo "$vms"
    echo "$containers"

    awk 'NR > 1 && $3 != "stopped" {bad=1}
         END {exit bad}' <<< "$vms" || rc=1

    awk 'NR > 1 && $2 != "stopped" {bad=1}
         END {exit bad}' <<< "$containers" || rc=1

    return "$rc"
}

stop_guests() {
    local rc=0

    echo "========== STOPPING GUESTS =========="

    pvenode stopall --force-stop 0 || rc=1
    verify_stopped || rc=1

    return "$rc"
}

start_guests() {
    echo "========== STARTING GUESTS =========="
    pvenode startall
    qm list
    pct list
}

postboot() {
    healthcheck

    echo "========== AUTOSTART VALIDATION =========="

    local guests id config status

    guests=$(qm list)

    for id in $(awk 'NR > 1 {print $1}' <<< "$guests"); do
        config=$(qm config "$id")

        if grep -q '^onboot: 1$' <<< "$config"; then
            status=$(qm status "$id")

            if [[ "$status" != "status: running" ]]; then
                die "Autostart VM $id is not running."
            fi

            echo "[OK] Autostart VM $id is running."

            if grep -Eq '^agent: (1(,|$)|.*enabled=1(,|$))' <<< "$config"; then
                local reachable=0

                for attempt in 1 2 3 4 5 6; do
                    if timeout 10s qm agent "$id" ping; then
                        reachable=1
                        break
                    fi
                    sleep 10
                done

                [[ $reachable -eq 1 ]] || die "Guest Agent VM $id unreachable."
                echo "[OK] Guest Agent VM $id reachable."
            fi
        fi
    done

    echo "[OK] Post-boot validation completed."
}

maintenance() {
    local audit plan

    healthcheck

    audit=$(dpkg --audit)
    [[ -z "$audit" ]] || die "Unfinished package operations: $audit"

    systemctl is-enabled --quiet pve-guests.service \
        || die "Guest autostart service is not enabled."

    echo "========== UPDATE PREFLIGHT =========="

    apt-get update -o APT::Update::Error-Mode=any

    plan=$(apt-get -s dist-upgrade)
    echo "$plan"

    if grep -q '^Remv ' <<< "$plan"; then
        die "Package removals require manual review."
    fi

    if ! grep -Eq '^(Inst|Conf) ' <<< "$plan"; then
        echo "[OK] No package updates required."
        return 0
    fi

    /usr/local/sbin/dc01-maintenance-guard.sh || die "DC01 maintenance guard failed. Updates cancelled."

    if ! stop_guests; then
        echo "[WARNING] Attempting to restore autostart guests."
        start_guests || true
        die "Guest shutdown failed. Updates cancelled."
    fi

    echo "========== INSTALLING UPDATES =========="

    apt-get -y --no-remove \
        -o Dpkg::Options::=--force-confold \
        dist-upgrade

    healthcheck

    echo "[OK] Updates completed. Rebooting host."
    systemctl reboot
}

echo
echo "========== HOMELAB MAINTENANCE =========="
echo "Started: $(date)"
echo "Mode: ${1:-none}"

case "${1:-}" in
    --check)
        healthcheck
        qm list
        pct list
        ;;
    --postboot)
        postboot
        ;;
    --test-cycle)
        stop_guests || die "Guest shutdown failed."
        start_guests
        ;;
    --shutdown)
        stop_guests || die "Guest shutdown failed."
        systemctl poweroff
        ;;
    --update)
        maintenance
        ;;
    *)
        echo "Usage: $0 --check|--postboot|--test-cycle|--shutdown|--update"
        exit 1
        ;;
esac

echo "Completed: $(date)"
