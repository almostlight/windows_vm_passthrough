<#
.SYNOPSIS
    VM-specific Windows setup for GPU passthrough guests.

.DESCRIPTION
    This script performs VM-specific setup including:
    - Winget installation
    - Package installation (WinFsp)
    - VirtIO drivers installation
    - Looking Glass installation
    - Virtual Display Driver (VDD) installation
    - Display Driver Uninstaller (DDU) download

    Steps are executed through Invoke-Step, so a single failing step is logged
    and the remaining steps still run. The exit code is 1 when any step failed.

.PARAMETER WhatIf
    If specified, shows what would be done without making any changes.

.EXAMPLE
    .\windows_setup_vm.ps1
    Runs the VM-specific Windows setup.

.EXAMPLE
    .\windows_setup_vm.ps1 -WhatIf
    Shows what would be configured without making changes.

.NOTES
    File Name: windows_setup_vm.ps1
    Author: AlmostLight
    License: As-is

    The script requires administrator privileges and will self-elevate if needed.
    Logs are written to %USERPROFILE%\scripts\vm-setup.<timestamp>.log
#>

[CmdletBinding()]
param (
    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'
$RepositoryRawBaseUrl = 'https://raw.githubusercontent.com/almostlight/windows_11/main'

# Load shared functions
$ModuleRoot = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path $MyInvocation.MyCommand.Path }
. (Join-Path $ModuleRoot 'SetupFunctions.ps1')

# --- Self-elevation ---
if (-not $WhatIf -and -not ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {

    $ElevatedScript = Join-Path $Env:TEMP "vm-setup-$PID.ps1"
    # The elevated copy dot-sources SetupFunctions.ps1 from its own directory,
    # so the file name has to match.
    $ElevatedFunctionsScript = Join-Path $Env:TEMP 'SetupFunctions.ps1'
    if ($PSCommandPath -and (Test-Path $PSCommandPath -PathType Leaf)) {
        Copy-Item $PSCommandPath $ElevatedScript -Force
        $SetupFunctionsSource = Join-Path $PSScriptRoot 'SetupFunctions.ps1'
        if (Test-Path $SetupFunctionsSource -PathType Leaf) {
            Copy-Item $SetupFunctionsSource $ElevatedFunctionsScript -Force
        }
    } else {
        Get-File -Url "$RepositoryRawBaseUrl/windows/windows_setup_vm.ps1" -Out $ElevatedScript
        Get-File -Url "$RepositoryRawBaseUrl/windows/SetupFunctions.ps1" -Out $ElevatedFunctionsScript
    }

    try {
        $Shell = (Get-Command pwsh -ErrorAction SilentlyContinue).Source
        if (-not $Shell) {
            $Shell = (Get-Command powershell.exe).Source
        }

        $Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$ElevatedScript`""
        $Process = Start-Process $Shell -ArgumentList $Arguments -Verb RunAs -Wait -PassThru
        exit $Process.ExitCode
    } finally {
        Remove-Item $ElevatedScript, $ElevatedFunctionsScript -Force -ErrorAction SilentlyContinue
    }
}

$BasePath = [Environment]::GetFolderPath('UserProfile')
$Downloads = Join-Path $BasePath 'Downloads'
$ScriptsPath = Join-Path $BasePath 'scripts'
$LogPath = Join-Path $ScriptsPath "vm-setup.$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss').log"

New-Item -ItemType Directory -Force -Path $Downloads, $ScriptsPath | Out-Null

# Write-SetupLog and Invoke-Step read these defaults from the script scope
$Script:LogPath = $LogPath
$Script:WhatIf = [bool]$WhatIf
$Script:HadErrors = $False

function Install-WingetPackage {
    <#
    .SYNOPSIS
        Installs a winget package when it is not already present.
    .PARAMETER Id
        Winget package ID, e.g. 'WinFsp.WinFsp'.
    .EXAMPLE
        Install-WingetPackage -Id 'WinFsp.WinFsp'
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [string]$Id
    )

    $Installed = & winget list --exact --id $Id `
        --accept-source-agreements --disable-interactivity 2>&1 | Out-String
    if ($Installed -match '(?im)\b' + [regex]::Escape($Id) + '\b') {
        Write-SetupLog -Msg "Skipping already installed package $Id"
        return
    }

    Write-SetupLog -Msg "Installing $Id"
    & winget install -e --id $Id --silent `
        --accept-package-agreements --accept-source-agreements `
        --disable-interactivity
    if ($LASTEXITCODE -ne 0) {
        throw "Winget failed for $Id with exit code $LASTEXITCODE"
    }
}

Write-SetupLog -Msg 'Starting VM provisioning'

Invoke-Step -Name 'winget' -ScriptBlock {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        $Pkg = Join-Path $Downloads 'winget.msixbundle'
        Get-File -Url 'https://aka.ms/getwinget' -Out $Pkg
        Add-AppxPackage $Pkg
        Start-Sleep -Seconds 5
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            throw "winget is still not available after installing $Pkg"
        }
    }
}

Invoke-Step -Name 'packages' -ScriptBlock {
    Install-WingetPackage -Id 'WinFsp.WinFsp'
}

Invoke-Step -Name 'virtio' -ScriptBlock {
    $File = Join-Path $Downloads 'virtio-win-guest-tools.exe'
    if (-not (Test-Path $File -PathType Leaf)) {
        Get-File -Url 'https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/latest-virtio/virtio-win-guest-tools.exe' -Out $File
    }
    Start-Process $File -ArgumentList '/quiet' -Wait
}

Invoke-Step -Name 'lookingglass' -ScriptBlock {
    $LgDir = Join-Path $Downloads 'lg'
    $Existing = if (Test-Path $LgDir) {
        Get-ChildItem $LgDir -Recurse -Filter 'looking-glass-host-setup.exe' |
            Select-Object -First 1
    }

    if (-not $Existing) {
        $Zip = Join-Path $Downloads 'lg.zip'
        Get-File -Url 'https://looking-glass.io/artifact/stable/host' -Out $Zip
        Expand-Archive $Zip $LgDir -Force
        $Existing = Get-ChildItem $LgDir -Recurse -Filter 'looking-glass-host-setup.exe' |
            Select-Object -First 1
    } else {
        Write-SetupLog -Msg 'Looking Glass already extracted, skipping download' -Type 'SUCCESS'
    }

    if (-not $Existing) {
        throw "looking-glass-host-setup.exe was not found under $LgDir"
    }
    Start-Process $Existing.FullName -Wait
}

Invoke-Step -Name 'vdd' -ScriptBlock {
    $VddInstallPath = 'C:\Program Files\VDD_Control'
    $VddExe = Get-ChildItem $VddInstallPath -Recurse -Filter 'VDD Control.exe' `
        -ErrorAction SilentlyContinue | Select-Object -First 1

    if ($VddExe) {
        Write-SetupLog -Msg "VDD already installed at $($VddExe.FullName), skipping download/install" -Type 'SUCCESS'
        return
    }

    New-Item $VddInstallPath -ItemType Directory -Force | Out-Null
    $Asset = Get-LatestGitHubAsset `
        -Repository 'VirtualDrivers/Virtual-Display-Driver' `
        -AssetPattern 'VDD.Control.*.zip'
    $Zip = Join-Path $Env:TEMP 'vdd.zip'
    Get-File -Url $Asset.Url -Out $Zip -ExpectedSha256 $Asset.Sha256
    Expand-Archive $Zip $VddInstallPath -Force
    Remove-Item $Zip -Force

    $Exe = Get-ChildItem $VddInstallPath -Recurse -Filter 'VDD Control.exe' |
        Select-Object -First 1
    if (-not $Exe) {
        throw "VDD Control.exe was not found under $VddInstallPath"
    }
    Start-Process $Exe.FullName
}

Invoke-Step -Name 'ddu' -ScriptBlock {
    $Path = Join-Path $Downloads 'DDU.exe'
    if (Test-Path $Path -PathType Leaf) {
        Write-SetupLog -Msg 'DDU is already downloaded, skipping download' -Type 'SUCCESS'
        return
    }
    Get-File -Url 'https://www.wagnardsoft.com/DDU/download/DDU%20v18.0.8.5.exe' -Out $Path
}

if ($Script:HadErrors) {
    Write-SetupLog -Msg "VM provisioning finished with errors, see $LogPath" -Type 'ERROR'
    exit 1
}

Write-SetupLog -Msg 'VM provisioning complete' -Type 'SUCCESS'
exit 0
