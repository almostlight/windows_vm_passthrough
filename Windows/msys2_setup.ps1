<#
.SYNOPSIS
    Configures MSYS2 development environment with Mingw-w64 UCRT toolchain.

.DESCRIPTION
    This script installs and configures MSYS2 with the necessary development tools
    (gcc, g++, gdb, make) for the UCRT environment. It also updates the system PATH
    to include MSYS2 binaries.

.PARAMETER WhatIf
    If specified, shows what would be done without making any changes.

.EXAMPLE
    .\msys2_setup.ps1
    Configures MSYS2 development environment.

.EXAMPLE
    .\msys2_setup.ps1 -WhatIf
    Shows what would be configured without making changes.

.NOTES
    File Name: msys2_setup.ps1
    Prerequisite: MSYS2 must be installed at C:\msys64
    Author: AlmostLight
    License: As-is
#>

[CmdletBinding()]
param (
    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'

# Load shared functions
$ModuleRoot = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path $MyInvocation.MyCommand.Path }
. (Join-Path $ModuleRoot 'SetupFunctions.ps1')

# Override Write-SetupLog to use the script's log file
function Write-SetupLog {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [string]$Msg,
        [ValidateSet('INFO', 'WARN', 'ERROR', 'SUCCESS', 'WHATIF')]
        [string]$Type = 'INFO'
    )

    $Line = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')][$Type] $Msg"
    Write-Host $Line
    if (-not $WhatIf) {
        Add-Content -Path $Script:LogPath -Value $Line
    }
}

$Date = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$BasePath = [Environment]::GetFolderPath('UserProfile')
$ScriptsPath = Join-Path $BasePath 'scripts'
$LogPath = Join-Path $ScriptsPath 'msys2_setup.log'

if ($WhatIf) {
    Write-Host "[WHATIF] MSYS2 setup started: $Date"
} else {
    New-Item -ItemType Directory -Force -Path $ScriptsPath | Out-Null
    Set-Content -Path $LogPath -Value "MSYS2 setup started: $Date"
}

Write-SetupLog -Msg 'Starting MSYS2 configuration' -Type 'INFO'
# --- Helper function to clean stale pacman lock files ---
function Clear-StalePacmanLock {
    param (
        [string]$Msys2Path
    )

    # In MSYS2, /var/lib/pacman/db.lck maps to $Msys2Path\var\lib\pacman\db.lck
    $LockFile = Join-Path $Msys2Path 'var\lib\pacman\db.lck'
    $staleLocksRemoved = 0

    if (Test-Path $LockFile -PathType Leaf) {
        # Check if lock file is older than 5 minutes (stale)
        $lockTime = (Get-Item $LockFile).LastWriteTime
        $age = (Get-Date) - $lockTime

        if ($age.TotalMinutes -gt 5) {
            Write-SetupLog -Msg "Removing stale pacman lock file: $LockFile (age: $($age.TotalMinutes) min)" -Type 'WARN'
            Remove-Item $LockFile -Force -ErrorAction SilentlyContinue
            $staleLocksRemoved++
        } else {
            Write-SetupLog -Msg "Active pacman lock detected at $LockFile (age: $($age.TotalMinutes) min) - will retry after pacman completes" -Type 'WARN'
        }
    }

    return $staleLocksRemoved
}


try {
    $Msys2Path = 'C:\msys64'

    if (-not (Test-Path $Msys2Path)) {
        Write-SetupLog -Msg "MSYS2 not found at $Msys2Path, skipping configuration" -Type 'WARN'
        return
    }

    Write-SetupLog -Msg 'Configuring MSYS2 development environment...'

    $PacmanPath = Join-Path $Msys2Path 'usr\bin\pacman.exe'
    if (-not (Test-Path $PacmanPath)) {
        Write-SetupLog -Msg "pacman not found at $PacmanPath, skipping MSYS2 configuration" -Type 'WARN'
        return
    }


    # Clean up any stale pacman lock files before starting
    $removedLocks = Clear-StalePacmanLock -Msys2Path $Msys2Path
    if ($removedLocks -gt 0) {
        Write-SetupLog -Msg "Removed $removedLocks stale pacman lock file(s)" -Type 'INFO'
    }
    
    # Fix SSL certificate issues by downloading ca-bundle.crt directly
    # MSYS2's pacman may fail due to expired SSL certificates (chicken-and-egg problem)
    # We download the certificates using PowerShell (which uses system cert store) and manually install
    $CaBundleUrl = 'https://curl.se/ca/cacert.pem'
    $CaBundleMsys2Path = Join-Path $Msys2Path 'usr\ssl\certs\ca-bundle.crt'
    $CaBundleMsys2TrustPath = Join-Path $Msys2Path 'etc\pki\tls\certs\ca-bundle.crt'
    
    Write-SetupLog -Msg 'Checking SSL certificates...'
    $SslCertsUpdated = $False
    if (Test-Path $CaBundleMsys2Path) {
        $CertFile = Get-Item $CaBundleMsys2Path
        # Check if file is older than 30 days (certificates expire every ~90 days)
        $Age = (Get-Date) - $CertFile.LastWriteTime
        if ($Age.TotalDays -gt 30) {
            Write-SetupLog -Msg "SSL certificate bundle is outdated (age: $($Age.TotalDays) days), updating..." -Type 'WARN'
            $SslCertsUpdated = $True
        }
    } else {
        Write-SetupLog -Msg "SSL certificate bundle not found, downloading..." -Type 'WARN'
        $SslCertsUpdated = $True
    }
    
    if ($SslCertsUpdated) {
        try {
            $TempFile = Join-Path $Env:TEMP 'cacert.pem'
            Write-SetupLog -Msg "Downloading SSL certificates from $CaBundleUrl..."
            # Use BITS transfer or Invoke-WebRequest with -SkipCertificateCheck if needed
            if (Get-Command Invoke-WebRequest -ErrorAction SilentlyContinue) {
                try {
                    Invoke-WebRequest -Uri $CaBundleUrl -OutFile $TempFile -TimeoutSec 30 -UseBasicParsing
                } catch {
                    Write-SetupLog -Msg "Invoke-WebRequest failed, trying Start-BitsTransfer..." -Type 'WARN'
                    if (Get-Command Start-BitsTransfer -ErrorAction SilentlyContinue) {
                        Start-BitsTransfer -Source $CaBundleUrl -Destination $TempFile -ErrorAction Stop
                    } else {
                        throw "Could not download SSL certificates: $_"
                    }
                }
            } else {
                throw "Invoke-WebRequest not available"
            }
            
            if (Test-Path $TempFile) {
                # Copy to both MSYS2 certificate locations
                $DestDirs = @(
                    (Split-Path $CaBundleMsys2Path -Parent),
                    (Split-Path $CaBundleMsys2TrustPath -Parent)
                )
                foreach ($Dir in $DestDirs) {
                    if (-not (Test-Path $Dir)) {
                        New-Item -ItemType Directory -Force -Path $Dir | Out-Null
                    }
                }
                
                if (Test-Path $CaBundleMsys2Path) { Remove-Item $CaBundleMsys2Path -Force }
                if (Test-Path $CaBundleMsys2TrustPath) { Remove-Item $CaBundleMsys2TrustPath -Force }
                
                Copy-Item $TempFile $CaBundleMsys2Path -Force
                Copy-Item $TempFile $CaBundleMsys2TrustPath -Force
                
                Remove-Item $TempFile -Force
                Write-SetupLog -Msg 'SSL certificates updated successfully' -Type 'SUCCESS'
            }
        } catch {
            Write-SetupLog -Msg "Failed to update SSL certificates: $($_.Exception.Message)" -Type 'WARN'
        }
    }
    
    # Try to update package database
    # Note: pacman doesn't have --trust-all flag. We use -Syy to force refresh even with errors
    Write-SetupLog -Msg 'Updating package database...'
    $UpdateArgs = '-Syy --noconfirm --disable-download-timeout'
    $UpdateProcess = Start-Process -FilePath $PacmanPath -ArgumentList $UpdateArgs -Wait -PassThru -NoNewWindow
    
    # Check if databases were synchronized successfully
    $DbSyncSuccess = ($UpdateProcess.ExitCode -eq 0)
    
    if (-not $DbSyncSuccess) {
        Write-SetupLog -Msg "pacman database sync failed with exit code $($UpdateProcess.ExitCode) (SSL issues likely), will try to install packages anyway" -Type 'WARN'
    }

    Write-SetupLog -Msg 'Installing gcc, g++, gdb, make via pacman...'
    $PacmanArgs = '-S --needed --noconfirm --disable-download-timeout mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-gdb mingw-w64-ucrt-x86_64-make'
    
    # If database sync failed, try with -S (install only) without -y (refresh) to avoid SSL issues
    if (-not $DbSyncSuccess) {
        Write-SetupLog -Msg 'Skipping database refresh due to SSL issues, trying install with existing database...' -Type 'WARN'
        $PacmanArgs = '-S --needed --noconfirm --disable-download-timeout mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-gdb mingw-w64-ucrt-x86_64-make'
    }
    
    $Process = Start-Process -FilePath $PacmanPath -ArgumentList $PacmanArgs -Wait -PassThru -NoNewWindow
    if ($Process.ExitCode -ne 0) {
        Write-SetupLog -Msg "pacman installation failed with exit code $($Process.ExitCode)" -Type 'WARN'
    } else {
        Write-SetupLog -Msg 'MSYS2 toolchain installed successfully' -Type 'SUCCESS'
    }

    Write-SetupLog -Msg 'Verifying gcc, g++, gdb installations...'
    $UcrtBinPath = Join-Path $Msys2Path 'ucrt64\bin'
    $Tools = @('gcc.exe', 'g++.exe', 'gdb.exe', 'make.exe')
    $MissingTools = @()

    foreach ($Tool in $Tools) {
        $ToolPath = Join-Path $UcrtBinPath $Tool
        if (-not (Test-Path $ToolPath)) {
            $MissingTools += $Tool
            Write-SetupLog -Msg "MISSING: $ToolPath not found" -Type 'WARN'
        } else {
            Write-SetupLog -Msg "FOUND: $ToolPath" -Type 'SUCCESS'
        }
    }

    if ($MissingTools.Count -gt 0) {
        Write-SetupLog -Msg "WARNING: Missing tools: $($MissingTools -join ', ')" -Type 'WARN'
    }

    Write-SetupLog -Msg 'Configuring PATH for MSYS2...'
    $UserPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $NewPaths = @()
    $NewPaths += Join-Path $Msys2Path 'ucrt64\bin'
    $NewPaths += Join-Path $Msys2Path 'mingw64\bin'
    $NewPaths += Join-Path $Msys2Path 'usr\bin'

    foreach ($NewPath in $NewPaths) {
        if ($UserPath -notlike "*$NewPath*") {
            $UserPath = "$NewPath;$UserPath"
        }
    }
    [Environment]::SetEnvironmentVariable('Path', $UserPath, 'User')

    $Env:Path = $UserPath

    Write-SetupLog -Msg 'MSYS2 PATH configuration complete' -Type 'INFO'
    Write-SetupLog -Msg 'Developer environment configured: MSYS2 with Mingw-w64 UCRT toolchain' -Type 'SUCCESS'

    Write-SetupLog -Msg 'MSYS2 configuration complete' -Type 'INFO'
} catch {
    Write-SetupLog -Msg "ERROR: $_" -Type 'ERROR'
    exit 1
}

if (-not $WhatIf) {
    Write-Host "MSYS2 setup log: $LogPath"
}
