$ErrorActionPreference = 'Stop'
$Config = Join-Path $PSScriptRoot 'sysmon-config.xml'
$Log = 'C:\Windows\Temp\Sysmon-Deployment.log'
$Sysmon = "$env:SystemRoot\System32\Sysmon.exe"

function Write-DeploymentLog {
    param([string]$Message)
    Add-Content -Path $Log -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - $Message"
}

try {
    $Service = Get-Service -Name Sysmon, Sysmon64, Sysmon64a -ErrorAction SilentlyContinue
    if ($Service) {
        Write-DeploymentLog "Existing Sysmon service detected. Status: $($Service.Status)"
        exit 0
    }
    if (-not (Test-Path $Config)) {
        throw 'Sysmon configuration file unavailable.'
    }
    $Feature = Get-WindowsOptionalFeature -Online -FeatureName Sysmon
    if ($Feature.State -ne 'Enabled') {
        Write-DeploymentLog 'Enabling Sysmon feature.'
        $Result = Enable-WindowsOptionalFeature -Online -FeatureName Sysmon -All -NoRestart
        if ($Result.RestartNeeded) {
            Write-DeploymentLog 'Restart required. Installation will resume next startup.'
            exit 0
        }
    }
    if (-not (Test-Path $Sysmon)) {
        throw 'Sysmon executable unavailable.'
    }
    & $Sysmon -i $Config
    if ($LASTEXITCODE -ne 0) {
        throw "Sysmon installation failed. Exit code: $LASTEXITCODE"
    }
    $Service = Get-Service -Name Sysmon
    if ($Service.Status -ne 'Running') {
        throw 'Sysmon service is not running.'
    }
    Write-DeploymentLog 'Sysmon installation successful.'
}
catch {
    Write-DeploymentLog "ERROR: $($_.Exception.Message)"
    exit 1
}
