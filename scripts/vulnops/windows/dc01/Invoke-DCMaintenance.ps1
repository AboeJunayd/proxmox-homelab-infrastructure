#Requires -RunAsAdministrator

param(
    [ValidateSet("Weekly", "PostBoot", "Daily", "Validate")]
    [string]$Mode = "Validate"
)

$ErrorActionPreference = "Stop"
$Root = "C:\ProgramData\Homelab\PatchMaintenance"
$Script = Join-Path $Root "Invoke-WindowsPatch.ps1"
$State = Join-Path $Root "maintenance-state.json"
$PowerShell = "$PSHOME\powershell.exe"
$ExitCode = 0

$Mutex = New-Object System.Threading.Mutex(
    $false, "Global\HomelabDCMaintenance"
)

function Get-BootID {
    (Get-CimInstance Win32_OperatingSystem).
        LastBootUpTime.ToUniversalTime().Ticks.ToString()
}

function Set-MaintenanceState($Phase) {
    @{
        Phase = $Phase
        BootID = Get-BootID
        Timestamp = (Get-Date).ToString("o")
    } | ConvertTo-Json | Set-Content $State
}

function Test-DNSHealth {
    $HostName = "dc01.ad.kcprojects.test"
    $Address = "10.10.20.10"

    $A = Resolve-DnsName $HostName -Type A `
        -Server $Address -DnsOnly

    if ($A.IPAddress -notcontains $Address) {
        throw "DC01 A-record validation failed"
    }

    $Records = @(
        "_ldap._tcp.dc._msdcs.ad.kcprojects.test",
        "_kerberos._tcp.ad.kcprojects.test"
    )

    foreach ($Record in $Records) {
        $Result = Resolve-DnsName $Record -Type SRV `
            -Server $Address -DnsOnly

        $Targets = @(
            $Result | Where-Object Type -eq "SRV" |
                ForEach-Object {
                    $_.NameTarget.TrimEnd(".")
                }
        )

        if ($Targets -notcontains $HostName) {
            throw "DNS SRV validation failed: $Record"
        }
    }

    Write-Host "DNS healthchecks passed"
}

function Invoke-PatchScript($PatchMode) {
    & $PowerShell -NoProfile -NonInteractive `
        -File $Script -Mode $PatchMode | Out-Host

    return $LASTEXITCODE
}

function Test-PostPatchHealth {
    Test-DNSHealth

    $Code = Invoke-PatchScript "Audit"

    if ($Code -ne 0) {
        throw "Post-patch audit failed"
    }

    $Info = New-Object -ComObject Microsoft.Update.SystemInfo

    if ($Info.RebootRequired) {
        throw "Pending reboot detected"
    }
}

$Log = Join-Path "$Root\Logs" (
    "controller-{0}-{1}.log" -f
        $Mode, (Get-Date -Format "yyyyMMdd-HHmmss")
)

if (-not $Mutex.WaitOne(0)) {
    $Mutex.Dispose()
    exit 1
}

Start-Transcript -Path $Log

try {
    if ($env:COMPUTERNAME -ne "DC01") {
        throw "Unexpected computer identity"
    }

    Write-Host "Maintenance mode: $Mode"

    switch ($Mode) {

        "Weekly" {
            if (Test-Path $State) {
                throw "Previous maintenance requires review"
            }

            $Now = Get-Date

            if ($Now.DayOfWeek -ne "Tuesday" -or
                $Now.Hour -ne 22) {
                throw "Outside maintenance start window"
            }

            $Deadline = $Now.Date.AddDays(1).AddHours(3)

            Set-MaintenanceState "Running"
            Test-DNSHealth

            $Code = Invoke-PatchScript "Install"

            if ($Code -eq 3010) {
                Set-MaintenanceState "AwaitingReboot"

                if ((Get-Date) -ge $Deadline) {
                    throw "Reboot deferred: maintenance window expired"
                }

                Write-Host "Controlled reboot requested"
                Restart-Computer
            }
            elseif ($Code -eq 0) {
                Test-PostPatchHealth
                Remove-Item $State
            }
            else {
                throw "Patch installation failed: $Code"
            }
        }

        "PostBoot" {
            if (Test-Path $State) {
                $Data = Get-Content $State -Raw |
                    ConvertFrom-Json

                if ($Data.Phase -ne "AwaitingReboot") {
                    throw "Unexpected maintenance state"
                }

                if ($Data.BootID -eq (Get-BootID)) {
                    throw "Expected reboot not detected"
                }

                Start-Sleep -Seconds 90
                Test-PostPatchHealth

                Remove-Item $State
                Write-Host "Post-reboot validation successful"
            }
        }

        "Daily" {
            if (Test-Path $State) {
                throw "Unfinished maintenance detected"
            }

            Update-MpSignature

            if ((Invoke-PatchScript "Audit") -ne 0) {
                throw "Daily audit failed"
            }
        }

        "Validate" {
            Test-PostPatchHealth
        }
    }

    Write-Host "Controller completed successfully"
}
catch {
    Write-Host "ERROR: $($_.Exception.Message)"
    $ExitCode = 1
}
finally {
    Stop-Transcript
    $Mutex.ReleaseMutex()
    $Mutex.Dispose()
}

exit $ExitCode
