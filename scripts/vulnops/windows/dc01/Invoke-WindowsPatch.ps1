#Requires -RunAsAdministrator

param(
    [ValidateSet("Audit", "Install")]
    [string]$Mode = "Audit"
)

$ErrorActionPreference = "Stop"
$Root = "C:\ProgramData\Homelab\PatchMaintenance"
$LogDir = Join-Path $Root "Logs"
$ExitCode = 0

New-Item -ItemType Directory -Path $LogDir -Force |
    Out-Null

$LogFile = Join-Path $LogDir (
    "patch-{0}.log" -f (Get-Date -Format "yyyyMMdd-HHmmss")
)

Start-Transcript -Path $LogFile

try {
    Write-Host "=== WINDOWS PATCH MAINTENANCE ==="
    Write-Host "Computer: $env:COMPUTERNAME"
    Write-Host "Mode: $Mode"

    if ($env:COMPUTERNAME -ne "DC01") {
        throw "Unexpected computer identity"
    }

    # Validate essential AD services
    foreach ($Name in @(
        "NTDS", "DNS", "Netlogon",
        "KDC", "DFSR", "W32Time"
    )) {
        $Service = Get-Service -Name $Name

        if ($Service.Status -ne "Running") {
            throw "Required service not running: $Name"
        }

        Write-Host "Service OK: $Name"
    }

    # AD diagnostics
    $HealthOutput = & dcdiag.exe /test:Advertising /test:Services /test:SysVolCheck /test:NetLogons
    $HealthExitCode = $LASTEXITCODE
    $HealthOutput | Write-Host

    if ($HealthExitCode -ne 0 -or
        ($HealthOutput -join "`n") -match "failed test") {
        throw "Domain controller healthcheck failed"
    }

    foreach ($Test in @(
        "Connectivity", "Advertising", "Services",
        "SysVolCheck", "NetLogons"
    )) {
        if (($HealthOutput -join "`n") -notmatch "passed test $Test\b") {
            throw "Missing successful test: $Test"
        }
    }

    # Check reboot state before installing
    $SystemInfo = New-Object -ComObject Microsoft.Update.SystemInfo

    if ($Mode -eq "Install" -and $SystemInfo.RebootRequired) {
        throw "Pending reboot detected"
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

    Write-Host "Available updates: $($Result.Updates.Count)"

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
            Write-Host "APPROVED: $($Update.Title)"
            [void]$Selected.Add($Update)
        }
        else {
            Write-Host "SKIPPED: $($Update.Title)"
        }
    }

    Write-Host "Approved updates: $($Selected.Count)"

    if ($Mode -eq "Install" -and $Selected.Count -gt 0) {

        foreach ($Update in $Selected) {
            if (-not $Update.EulaAccepted) {
                $Update.AcceptEula()
            }
        }

        $Downloader = $Session.CreateUpdateDownloader()
        $Downloader.Updates = $Selected
        Write-Host "Download started"; $DownloadResult = $Downloader.Download(); Write-Host "Download completed"

        if ($DownloadResult.ResultCode -ne 2) {
            throw "Update download failed"
        }

        $Installer = $Session.CreateUpdateInstaller()
        $Installer.Updates = $Selected
        $Installer.AllowSourcePrompts = $false

        Write-Host "Installation started"; $InstallResult = $Installer.Install(); Write-Host "Installation completed"

        for ($i = 0; $i -lt $Selected.Count; $i++) {
            $UpdateResult = $InstallResult.GetUpdateResult($i)

            Write-Host (
                "{0} | ResultCode={1} | HRESULT={2}" -f
                $Selected.Item($i).Title,
                $UpdateResult.ResultCode,
                $UpdateResult.HResult
            )
        }

        Write-Host "Reboot required: $($InstallResult.RebootRequired)"

        if ($InstallResult.ResultCode -ne 2) {
            throw "Update installation unsuccessful"
        }

        if ($InstallResult.RebootRequired) {
            $ExitCode = 3010
        }
    }

    Write-Host "Processing completed successfully"
}
catch {
    Write-Host "ERROR: $($_.Exception.Message)"
    $ExitCode = 1
}
finally {
    Stop-Transcript
}

exit $ExitCode
