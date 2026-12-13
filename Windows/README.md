# Windows Setup Scripts

[windows_setup.ps1](windows_setup.ps1) is a PowerShell script for general Windows system setup, software installation, and configuration.
[windows_setup_vm.ps1](windows_setup_vm.ps1) is a separate script for VM-only installation, including VirtIO, Looking Glass, VDD, and WinFsp.
[winget-packages.txt](winget-packages.txt) contains the package IDs installed by [windows_setup.ps1](windows_setup.ps1). Lines beginning with `#` are disabled.

##  Quick Start

**Tip**: Create a system restore point before running:
```powershell
Checkpoint-Computer -Description "Before Automation Script" -RestorePointType "MODIFY_SETTINGS"
```

### One-Line Installation

```powershell
irm https://raw.githubusercontent.com/almostlight/WindowsSetup/main/Windows/windows_setup.ps1 | iex
```

Git is required because the setup clones the repository directly; install Git
before running the one-line command if it is not already available.

#### Or, for latest features:

```powershell
irm https://raw.githubusercontent.com/almostlight/WindowsSetup/feature/Windows/windows_setup.ps1 | iex
```

### Manual Installation

1. Download the script:
```powershell
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/almostlight/WindowsSetup/main/Windows/windows_setup.ps1" -OutFile "windows_setup.ps1"
```

2. Review the script:
```powershell
notepad windows_setup.ps1
```

3. Run the script as Administrator:
```powershell
.\windows_setup.ps1
```

For a VM with GPU passthrough, run the independent VM-specific script separately:

```powershell
irm https://raw.githubusercontent.com/almostlight/WindowsSetup/main/Windows/windows_setup_vm.ps1 | iex
```

##  What It Does

### Infrastructure Setup
-  Automatic administrator privilege checking and elevation
-  Uses the current user's home directory for configuration
-  Logging to `%USERPROFILE%\scripts\setup.<timestamp>.log`

### Package Managers & Core Tools
- **Chocolatey** - Windows package manager
- **Winget** - Microsoft's official package manager
- **Git** - Version control system
- **PowerShell 7** - Latest PowerShell version
- **7-Zip** - File compression utility

### System Software
- **OpenSSH Server** - Remote SSH access (with firewall rules)
- **PowerToys** - Microsoft productivity utilities
- **NSSM** - Non-Sucking Service Manager
- **Ungoogled Chromium** - Privacy-focused browser

### Monitoring & Utilities
- **HWiNFO64** - Hardware monitoring and diagnostics
- **Autologon** - Automatic login configuration (64-bit and 32-bit)

### Virtualization & Remote Gaming
- Installed by [windows_setup_vm.ps1](windows_setup_vm.ps1), not by the general setup script:
- **Display Driver Uninstaller (DDU)** - Clean GPU driver removal
- **Looking Glass** - Low-latency KVM frame relay
- **Virtual Display Driver** - Virtual monitor creation
- **virtio-win-guest-tools** - VirtIO drivers for Windows guests
- **WinFSP** - Windows File System Proxy

### System Configuration
-  **Enable RDP** - Remote Desktop Protocol
-  **Enable Administrator account** - Built-in admin account
-  **Enable sudo** - PowerShell sudo functionality
-  **Show hidden files** - Explorer configuration
-  **Classic context menu** - Restore Windows 10 style menu (Win 11)
-  **Minimal taskbar** - Hide Search, Task View, Widgets, Chat, Copilot, and the input indicator (`HKCU:\Control Panel\Input Method\ShowStatus=2`)
-  **Polish keyboard layout** - Configure `pl-PL` with the `0415:00000415` keyboard
-  **Disable web search in Start** - Remove Bing from Start menu
-  **Windows Defender exclusions** - Exclude automation directory
-  **Autologon configuration** - Registry keys for automatic login
-  **Quick Access shortcuts** - Add Startup folder
-  **Hyper-V enabled by default** - Enables `Microsoft-Hyper-V-All`, `VirtualMachinePlatform`, and `Microsoft-Windows-Subsystem-Linux` with `-NoRestart` (no prompt; a restart finishes activation)
-  **Scheduled-task debloat** - Disable selected Windows telemetry and consumer-experience tasks (tasks are kept and can be re-enabled)
-  **App autostart disabled** - Removes Discord, Teams, and other third-party apps from the Run/RunOnce registry keys, Startup folders, and logon-trigger scheduled tasks; blocks their StartupApproved entries (0x03) so re-added Run entries stay off; disables the new Teams startup task (`AppModel\SystemAppData\...\TeamsTfwStartupTask` `State=0`, the documented MSTeams remediation); and sets Discord's `OPEN_ON_STARTUP=false`
-  **Komorebi themes** - Install full Komorebi and komorebi-bar configs with the custom dark blue/gold theme
-  **Theme assets** - Deploy the editor, terminal, and wallpaper themes from the [`themes`](https://github.com/almostlight/themes) submodule (dark variant selected by default; see [Theme assets](#theme-assets))
-  **Komorebi supervision** - Register a dedicated Scheduled Task that keeps `komorebi` and one `komorebi-bar` per monitor running after logon (a single bar when displays are duplicated, so bars do not stack) and restarts the watchdog if it fails
-  **Workspace auto-launch** - At logon, `windows-startup.ps1` runs `scripts\open-workspace-apps.ps1` when `workspace-apps.json` exists in the home directory; it waits for komorebi, then opens each listed program in its named komorebi workspace via `komorebic focus-monitor-workspace` / `move-to-workspace`. Edit `workspace-apps.json` to change the program-to-workspace mapping, run the script manually with `-WhatIf` to preview, or delete the file to disable

## Theme assets

Editor, terminal, and wallpaper themes live in the [`almostlight/themes`](https://github.com/almostlight/themes) repository, which this repository mounts as the `themes` submodule. The setup initialises the submodule when the clone leaves it empty and deploys what it finds by file type, so a new theme directory needs no script change:

| Asset | Deployed to | Behaviour |
| --- | --- | --- |
| `*.vim` | `%USERPROFILE%\.vim\colors` and `%USERPROFILE%\vimfiles\colors` | Symlinked, so editing the submodule updates vim (MSYS2) and Windows vim |
| a `vscode*` directory with a `package.json` | `%USERPROFILE%\.vscode\extensions\<publisher>.<name>-<version>` | Copied, then `workbench.colorTheme` is set to the manifest's `vs-dark` theme |
| `*terminal*.json` scheme arrays | Windows Terminal `settings.json` | Merged into `schemes`, then `profiles.defaults.colorScheme` is set to the first scheme whose name contains `Dark` |
| `default.png`, `default_lock.png` | `%USERPROFILE%\.config` | Symlinked and applied as desktop and lock screen wallpaper |

The submodule currently ships `navy-gold/`: `navy-gold.vim`, `navy-gold-light.vim`, the `vscode-navy-gold` extension, `windows-terminal-navy-gold.json`, and the two wallpapers. Nested submodules (KDE and icon themes) are left uninitialised because only the Windows assets are deployed. An empty or missing submodule logs a warning and leaves the machine unchanged; vim only uses the scheme once `.vimrc` selects it (`colorscheme navy-gold`), which comes from the [dotfiles](https://github.com/almostlight/dotfiles) repository.

Theme updates arrive with a new submodule commit. To pull them into an existing machine:

```powershell
git -C "$env:USERPROFILE\.almostlight-windows-setup" submodule update --remote themes
.\windows_setup.ps1
```

##  Security Considerations

### Before Running
1. **Review the script** - Always examine scripts before running them

### What Gets Modified
- **Registry changes** - Explorer settings, autologon, context menu
- **Firewall rules** - OpenSSH, RDP
- **Windows Defender** - Exclusion for `C:\Users\Public\Automation`
- **System accounts** - Enables Administrator account
- **Installed software** - Multiple applications and utilities
- **Temporary setup files** - Only the script's private `%TEMP%\WindowsSetup-<process id>` directory is removed; the rest of `%TEMP%` is left untouched.

### Exclusions
The script adds `C:\Users\Public\Automation` to Windows Defender exclusions. This is necessary for automation scripts but means:
- Files in this directory won't be scanned automatically
- Only place trusted scripts here
- Manually scan if suspicious

##  Logging

All actions are logged to `%USERPROFILE%\scripts\setup.<timestamp>.log` with:
- Timestamps for each action
- Success/Error/Warning classifications
- Detailed error messages for troubleshooting

View the log:
```powershell
notepad "$env:USERPROFILE\scripts\setup.<timestamp>.log"
```

##  What Requires Manual Action

Some items require manual configuration after the script runs:

- **Autologon** - enter your credentials
- **System Restart** - Some changes may require a reboot to apply fonts, language, and taskbar changes. The script does not reboot automatically.

## Dry run and verification

Use `-WhatIf` to collect preferences and print the setup phases without making changes:

```powershell
.\windows_setup.ps1 -WhatIf
```

Each normal run creates a timestamped log at
`%USERPROFILE%\scripts\setup.<timestamp>.log`. The script verifies the input-method
indicator, taskbar values, keyboard layout, Hyper-V state, deployed startup script,
scheduled startup/watchdog tasks, the Teams startup-task state, and that no
third-party autostart entries remain before finishing. A failed verification is logged as an
error and causes the script to return exit code `1`. The repository is cloned
with Git; there is no ZIP-download fallback.

## ️ Troubleshooting

### Script won't run
```powershell
# Set execution policy
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
```

### Installation failures
- Check the log file at `%USERPROFILE%\scripts\setup.<timestamp>.log`
- Ensure stable internet connection
- Verify administrator privileges
- Temporarily disable antivirus

### Chocolatey errors
```powershell
# Reinstall Chocolatey
Remove-Item C:\ProgramData\chocolatey -Recurse -Force
# Re-run the script
```

##  Additional Resources

- [PowerShell Documentation](https://docs.microsoft.com/powershell/)
- [Chocolatey Packages](https://community.chocolatey.org/packages)
- [Winget Packages](https://winget.run/)
- [Chris Titus Tech Utility](https://christitus.com/windows-tool/)
