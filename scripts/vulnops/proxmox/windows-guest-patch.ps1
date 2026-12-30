#Requires -RunAsAdministrator

param(
    [ValidateSet("Audit", "Install")]
    [string]$Mode = "Audit",

    [ValidateSet("WIN11-01", "WIN11-02")]
    [string]$ExpectedComputer = "WIN11-01"
)

$ErrorActionPreference = "Stop"
$Root = "C:\Windows\Logs\HomelabPatch"
$LogDir = Join-Path $Root "Logs"
$ExitCode = 0

New-Item -ItemType Directory -Path $LogDir -Force |
    Out-Null

$LogFile = Join-Path $LogDir (
    "patch-{0}.log" -f (Get-Date -Format "yyyyMMdd-HHmmss")
)

Start-Transcript -Path $LogFile

try {
    Write-Output "=== WINDOWS PATCH MAINTENANCE ==="
    Write-Output "Computer: $env:COMPUTERNAME"
    Write-Output "Mode: $Mode"

    if ($env:COMPUTERNAME -ne $ExpectedComputer) {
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
            throw "Required service not running: $Name"
        }
    }

    if ((Get-Volume -DriveLetter C).SizeRemaining -lt 15GB) {
        throw "Insufficient disk space"
    }

    Write-Output "Workstation healthchecks passed"

    # Check reboot state before installing
    $SystemInfo = New-Object -ComObject Microsoft.Update.SystemInfo

    if ($Mode -eq "Install" -and $SystemInfo.RebootRequired) {
        throw "Pending reboot detected"
    }

    if ($Mode -eq "Install") {
        Write-Output "Updating Defender signatures"
        Update-MpSignature
    }

    # Windows Update scan
    $Session = New-Object -ComObject Microsoft.Update.Session
    $Searcher = $Session.CreateUpdateSearcher()

    $Result = $Searcher.Search(
        "IsInstalled=0 and IsHidden=0 and Type='Software' and BrowseOnly=0"
    )

    if ($Result.ResultCode -ne 2) {
        throw "Update scan failed: $($Result.ResultCode)"
    }

    Write-Output "Available updates: $($Result.Updates.Count)"

    # Approved update classifications
    $ApprovedCategories = @(
        "0fa1201d-4330-4fa8-8ae9-b877473b6441", # Security
        "e6cf1350-c01b-414d-a61f-263d14d133b4", # Critical
        "28bc880e-0592-4cbf-8f95-c79b17911d5f"  # Rollups
    )

    $ApprovedKBs = @("890830", "5007651")

    $Selected = New-Object -ComObject Microsoft.Update.UpdateColl

    foreach ($Update in $Result.Updates) {
        $KBs = @($Update.KBArticleIDs | ForEach-Object { "$_" })

        $CategoryIDs = @(
            for ($i = 0; $i -lt $Update.Categories.Count; $i++) {
                $Update.Categories.Item($i).CategoryID
            }
        )

        $Approved = $false

        foreach ($ID in $CategoryIDs) {
            if ($ApprovedCategories -contains $ID) {
                $Approved = $true
            }
        }

        foreach ($KB in $KBs) {
            if ($ApprovedKBs -contains $KB) {
                $Approved = $true
            }
        }

        # Exclude previews and Defender signatures.
        # Signatures will have their own schedule.
        if ($Update.Title -match "\bPreview\b" -or
            $KBs -contains "2267602" -or
            $Update.InstallationBehavior.CanRequestUserInput) {
            $Approved = $false
        }

        if ($Approved) {
            Write-Output "APPROVED: $($Update.Title)"
            [void]$Selected.Add($Update)
        }
        else {
            Write-Output "SKIPPED: $($Update.Title)"
        }
    }

    Write-Output "Approved updates: $($Selected.Count)"

    if ($Mode -eq "Install" -and $Selected.Count -gt 0) {

        foreach ($Update in $Selected) {
            if (-not $Update.EulaAccepted) {
                $Update.AcceptEula()
            }
        }

        $Downloader = $Session.CreateUpdateDownloader()
        $Downloader.Updates = $Selected
        Write-Output "Download started"; $DownloadResult = $Downloader.Download(); Write-Output "Download completed"

        if ($DownloadResult.ResultCode -ne 2) {
            throw "Update download failed"
        }

        $Installer = $Session.CreateUpdateInstaller()
        $Installer.Updates = $Selected
        $Installer.AllowSourcePrompts = $false

        Write-Output "Installation started"; $InstallResult = $Installer.Install(); Write-Output "Installation completed"

        for ($i = 0; $i -lt $Selected.Count; $i++) {
            $UpdateResult = $InstallResult.GetUpdateResult($i)

            Write-Output (
                "{0} | ResultCode={1} | HRESULT={2}" -f
                $Selected.Item($i).Title,
                $UpdateResult.ResultCode,
                $UpdateResult.HResult
            )
        }

        Write-Output "Reboot required: $($InstallResult.RebootRequired)"

        if ($InstallResult.ResultCode -ne 2) {
            throw "Update installation unsuccessful"
        }

        if ($InstallResult.RebootRequired) {
            $ExitCode = 3010
        }
    }

    Write-Output "Processing completed successfully"
}
catch {
    Write-Output "ERROR: $($_.Exception.Message)"
    $ExitCode = 1
}
finally {
    Stop-Transcript
}

exit $ExitCode
