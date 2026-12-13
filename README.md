# windows_11

Configuration and setup scripts for a Windows 11 guest with GPU passthrough and
Looking Glass, plus the Windows desktop environment used inside it (komorebi,
whkd, AutoHotkey).

Two halves:

- `linux/` — host-side setup: builds Looking Glass, installs libvirt hooks,
  reserves hugepages, fixes VM networking, and launches the VM.
- `windows/` — guest-side setup: installs the Windows packages and the desktop
  dotfiles that make up the tiling workflow.

## Repository layout

```
linux/
  setup.sh               One-time host setup (packages, Looking Glass, hooks, launcher)
  launch_vm.sh           Starts the VM and looking-glass-client, tails the LG log
  fix_libvirt_nat.sh     NAT/forwarding rules for libvirt networks (installed as fix-libvirt-nat)
  vm_start.sh            Hook: supergfxctl -m Vfio            (prepare/begin)
  vm_stop.sh             Hook: supergfxctl -m Integrated      (release/end)
  hugepages_start.sh     Hook: allocate hugepages for the VM  (prepare/begin)
  hugepages_stop.sh      Hook: release hugepages              (release/end)
  logo.svg               Icon for the desktop launcher

windows/
  SetupFunctions.ps1     Shared PowerShell library (logging, steps, downloads, helpers)
  windows_setup_vm.ps1   Guest provisioning: winget, WinFsp, VirtIO, Looking Glass, VDD, DDU
  home/
    komorebi.json        Komorebi tiling configuration (workspaces, rules, theme)
    komorebi.bar.json    komorebi-bar config for monitor 0
    workspace-apps.json  Programs to open per workspace at logon
    .config/whkdrc       whkd keybindings
    scripts/
      windows-startup.ps1      Logon entry point (also runs the bar watchdog)
      open-workspace-apps.ps1  Opens programs in their komorebi workspaces
      keep_taskbar_hidden.ps1  Hides the Windows taskbar while komorebi-bar runs
      autohotkey/master.ahk    Main AutoHotkey v2 script
      autohotkey/loop_accept.ahk  Hold-free click+Enter loop for AFK accepting
```

## Linux host

Requirements: a libvirt domain whose name contains `win` (the first match is
used), GPU passthrough already configured, and `looking-glass-client` either
installed or built by the setup script.

```bash
cd linux
./setup.sh
```

`setup.sh` relies on `sudo` for system changes and does the following:

1. Installs the build dependencies for Looking Glass for apt, pacman or dnf
   based distributions.
2. Builds `looking-glass-client` into `~/.local` unless it is already on `PATH`.
3. Installs the desktop launcher (`~/.local/share/applications`), its icon, and
   `~/.local/bin/<vm>_launch` + `~/.local/bin/fix-libvirt-nat`.
4. Installs the libvirt hooks into `/etc/libvirt/hooks/qemu.d/<vm>/`:

   | Hook                                    | Source                | Purpose                        |
   | --------------------------------------- | --------------------- | ------------------------------ |
   | `prepare/begin/10-asusd-vfio.sh`        | `vm_start.sh`         | Switch GPU to VFIO             |
   | `prepare/begin/20-reserve-hugepages.sh` | `hugepages_start.sh`  | Allocate hugepages for the VM  |
   | `release/end/10-release-hugepages.sh`   | `hugepages_stop.sh`   | Release hugepages              |
   | `release/end/40-asusd-integrated.sh`    | `vm_stop.sh`          | Switch GPU back to integrated  |

5. Writes `/etc/libvirt/hooks/qemu.d/<vm>/vm-vars.conf` if it is missing. It
   contains `VM_MEMORY` (MiB), which the hugepages hook divides by the kernel
   page size. Set it to the VM's `<memory>` value.
6. Adds the current user to the `libvirt` and `kvm` groups.
7. Blacklists `nouveau`/`nova_core`, sets `nvidia_drm.modeset=1` in
   `/etc/default/grub` and regenerates the boot configuration.
8. Runs `supergfxctl -m Vfio` when `supergfxctl` is available.

Launch the VM from the application menu, or directly:

```bash
linux/launch_vm.sh
```

`launch_vm.sh` creates `/dev/shm/looking-glass` with the right ownership, runs
`fix-libvirt-nat`, starts the user `pipewire`/`wireplumber` units, starts the
domain, opens `virt-manager` and runs `looking-glass-client`, waiting up to 60
seconds for the domain to report `running`. Output goes to
`~/.local/share/looking-glass-logs/<vm>_lg.log`.

`fix_libvirt_nat.sh` (installed as `fix-libvirt-nat`) is safe to run as a normal
user: it escalates only the firewall/sysctl steps. It starts or defines the
default libvirt NAT network, adds `MASQUERADE` and `FORWARD` rules for each
libvirt network subnet, enables `net.ipv4.ip_forward`, and warns when
`dnsmasq` is not running.

## Windows guest

Run PowerShell as an administrator (the script self-elevates if needed):

```powershell
.\windows\windows_setup_vm.ps1
.\windows\windows_setup_vm.ps1 -WhatIf    # dry run
```

It installs winget (if missing), `WinFsp.WinFsp`, the VirtIO guest tools, the
Looking Glass host, the Virtual Display Driver, and downloads DDU. Each step is
independent: a failure is logged and the remaining steps still run, and the
script exits with code 1 if anything failed. Logs:
`%USERPROFILE%\scripts\vm-setup.<timestamp>.log`.

`SetupFunctions.ps1` is the shared library that `windows_setup_vm.ps1`
dot-sources. It provides `Write-SetupLog`, `Write-Phase`, `Invoke-Step`,
`Assert-SetupCheck`, `Read-TimedChoice`, `Get-File`, `Get-RawRepositoryFile`,
`Get-LatestGitHubAsset`, `Restart-ExplorerShell`, `Set-SymbolicLink`,
`Set-RegistryValue`, `Get-WindowsFeatureState`, `Get-WindowsFeatureStateMap` and
`Enable-HyperV`. Functions that take `-LogPath`/`-WhatIf` default to
`$Script:LogPath`/`$Script:WhatIf`, so a caller sets those two variables once.

## Windows desktop

Copy `windows/home/` into the user profile so the layout matches:

```
%USERPROFILE%\komorebi.json
%USERPROFILE%\komorebi.bar.json
%USERPROFILE%\workspace-apps.json
%USERPROFILE%\.config\whkdrc
%USERPROFILE%\scripts\windows-startup.ps1
%USERPROFILE%\scripts\open-workspace-apps.ps1
%USERPROFILE%\scripts\keep_taskbar_hidden.ps1
%USERPROFILE%\scripts\autohotkey\master.ahk
%USERPROFILE%\scripts\autohotkey\loop_accept.ahk
```

Expected tools: [komorebi](https://github.com/LGUG2Z/komorebi) (with whkd) in
`C:\Program Files\komorebi`, AutoHotkey v2 in `C:\Program Files\AutoHotkey\v2`,
PowerToys, Windows Terminal, 7-Zip.

### Logon flow

`windows-startup.ps1` is the logon entry point (shortcut or scheduled task).
It raises process priorities, starts PowerToys, starts `master.ahk` once, and
spawns `open-workspace-apps.ps1` detached when `workspace-apps.json` exists.

Run it in watchdog mode to keep the window manager alive across logons and
display changes:

```powershell
powershell -NoProfile -WindowStyle Hidden -File %USERPROFILE%\scripts\windows-startup.ps1 -BarWatchdog
```

The watchdog is single-instance (named mutex). It restarts `komorebi` when it
disappears, runs one `komorebi-bar` per bar config it finds
(`komorebi.bar.json`, `komorebi.bar.<n>.json`) — except when the displays are
duplicated, where it collapses to a single bar — and stops extra bars.

`keep_taskbar_hidden.ps1` hides `Shell_TrayWnd` while a `komorebi-bar` process
exists and restores the taskbar's previous visibility when it exits.

### Workspace apps

`workspace-apps.json` maps programs to workspace names. Names must match
`komorebi.json`; they are resolved to monitor/workspace indices through that
file, so the emoji names never pass through the command line.

```json
{
  "workspaces": [
    { "name": "♬", "apps": [ { "name": "Spotify", "path": "%LOCALAPPDATA%\\Spotify\\Spotify.exe", "processName": "Spotify" } ] }
  ]
}
```

App entry fields: `name`, `path` (environment variables expanded), optional
`args`, `workingDirectory`, `processName` (defaults to the executable name) and
`waitForWindow` (default `true`). Programs that are already running are left
alone. Preview with:

```powershell
%USERPROFILE%\scripts\open-workspace-apps.ps1 -WhatIf
%USERPROFILE%\scripts\open-workspace-apps.ps1 -Workspace "♬"
```

Logs go to `%USERPROFILE%\scripts\open-workspace-apps.<timestamp>.log` (not in
`-WhatIf` mode).

### Keyboard shortcuts

Window management comes from `whkdrc`; everything else is AutoHotkey.

| Keys               | Action                                    |
| ------------------ | ----------------------------------------- |
| `win + enter`      | Windows Terminal                          |
| `win + shift + enter` | Windows Terminal with a WSL tab        |
| `win + h/j/k/l`    | Focus left/down/up/right                  |
| `win + shift + h/j/k/l` | Move window                          |
| `win + ctrl + h/j/k/l` | Stack window                         |
| `win + alt + h/j/k/l` | Resize axis                          |
| `win + 1..9`       | Focus workspace                           |
| `win + shift + 1..9` | Move window to workspace                |
| `win + t` / `win + m` | Toggle float / monocle                 |
| `win + p`          | Toggle pause                              |
| `win + shift + o`  | Reload whkd configuration                 |
| `win + shift + c`  | Restart komorebi with whkd and bar        |
| `win + o`          | Restart whkd                              |
| `win + shift + e`  | Log off                                   |
| `caps lock`        | Escape                                    |
| `shift + caps lock` | Toggle caps lock                         |
| `win + e`          | Explorer                                  |
| `win + q`          | Close window                              |
| `ctrl + alt + t`   | Toggle Windows/Office dark and light theme |
| `win + shift + a`  | Extract the selected archive with 7-Zip   |
| `ctrl + alt + enter` | Start/stop the click+Enter loop (`loop_accept.ahk`) |
| `ctrl + alt + esc` | Stop the click+Enter loop                 |
| `ctrl + alt + up/down` | Media mute / play-pause               |
| `ctrl + alt + left/right` | Media previous / next              |

## Logs and troubleshooting

- Guest setup and workspace scripts log to `%USERPROFILE%\scripts\`;
  `windows-startup.ps1` reports through `Write-Warning` instead of a log file.
- Looking Glass output: `~/.local/share/looking-glass-logs/<vm>_lg.log`.
- No picture in Looking Glass: confirm the shared memory file ownership
  (`ls -l /dev/shm/looking-glass`), the VDD driver in the guest, and that
  `vm_start.sh` actually switched the GPU to VFIO (`supergfxctl -g`).
- VM start fails: the libvirt hooks live in
  `/etc/libvirt/hooks/qemu.d/<vm>/` and must be executable. A hook exiting
  non-zero aborts the start, so check `journalctl -u libvirtd` and
  `hugepages_start.sh` output.
- `open-workspace-apps.ps1` reports `komorebi did not respond`: the watchdog
  has not started `komorebi` yet, or `komorebic.exe` is not in
  `C:\Program Files\komorebi\bin`.

## Notes on this repository

- The setup scripts (`windows_setup_vm.ps1`, `open-workspace-apps.ps1`) support
  `-WhatIf` and log with timestamps and levels.
- Shell scripts are checked in with LF endings (`*.sh eol=lf` in
  `.gitattributes`); CRLF would break the shebang on Linux. PowerShell and
  AutoHotkey files stay CRLF.
- `windows_setup_vm.ps1` bootstraps itself from
  `https://raw.githubusercontent.com/almostlight/windows_11/main` when run
  without a local copy (only used for the self-elevation copy). If the default
  branch or the `windows/` path changes, update `$RepositoryRawBaseUrl` there
  and `-BaseUrl` in `Get-RawRepositoryFile`.
- The DDU download URL pins a DDU version; update it when a newer release is
  needed.

## Contributing

1. Fork the repository.
2. Make changes and test them on a (relatively) clean Windows installation and
   on the Linux host.
3. Submit a pull request.

## License

These scripts are provided as-is. Use at your own risk.
