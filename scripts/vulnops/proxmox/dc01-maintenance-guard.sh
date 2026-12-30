#!/bin/bash

set -Eeuo pipefail

echo "========== DC01 MAINTENANCE GUARD =========="

PS_CODE=$(cat <<'POWERSHELL'
$ErrorActionPreference = "Stop"

if ($env:COMPUTERNAME -ne "DC01") {
    throw "Unexpected VM identity"
}

$State = "C:\ProgramData\Homelab\PatchMaintenance\maintenance-state.json"

if (Test-Path $State) {
    throw "Unfinished DC01 maintenance"
}

$Tasks = @(
    "Homelab-DC01-Daily",
    "Homelab-DC01-Weekly",
    "Homelab-DC01-PostBoot"
)

foreach ($Task in $Tasks) {
    $Status = (Get-ScheduledTask -TaskName $Task).State

    if ($Status -notin @("Ready", "Disabled")) {
        throw "$Task is not idle: $Status"
    }
}

$Session = New-Object -ComObject Microsoft.Update.Session
$Installer = $Session.CreateUpdateInstaller()

if ($Installer.IsBusy) {
    throw "Windows Update installation active"
}

$Info = New-Object -ComObject Microsoft.Update.SystemInfo

if ($Info.RebootRequired) {
    throw "Windows Update reboot pending"
}

Write-Output "MAINTENANCE_SAFE"
POWERSHELL
)

RESULT=$(timeout 60s qm guest exec 102 -- \
    powershell.exe -NoProfile -NonInteractive \
    -Command "$PS_CODE")

python3 -c '
import json
import sys

r = json.load(sys.stdin)

if (
    r.get("exited") != 1
    or r.get("exitcode") != 0
    or r.get("out-data", "").strip() != "MAINTENANCE_SAFE"
):
    print("[ERROR] DC01 maintenance guard failed:", r)
    sys.exit(1)

print("[OK] DC01 safe for planned host maintenance.")
' <<< "$RESULT"
