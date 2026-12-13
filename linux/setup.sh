#!/bin/bash

DIR="$(dirname "$(realpath "$0")")"
BIN_DIR="$HOME/.local/bin"
VM_NAME=$(sudo virsh -c qemu:///system list --all --name | grep -i "win" | head -n 1 | tr -d '[:space:]')

if [[ -z "$VM_NAME" ]]; then
    echo "No libvirt domain matching 'win' was found. Create the VM and run this script again." >&2
    exit 1
fi

HOOK_DIR="/etc/libvirt/hooks/qemu.d/${VM_NAME}"
TARGET="$HOME/.local/share/applications/${VM_NAME}-looking-glass.desktop"
ICON_TARGET="$HOME/.local/share/icons/${VM_NAME}-looking-glass.svg"
LAUNCHER_TARGET="$BIN_DIR/${VM_NAME}_launch"

chmod +x "$DIR"/*.sh

if [[ -f "$TARGET" ]]; then
    read -p "File '$TARGET' already exists. Overwrite? [y/N] " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Operation cancelled."
        exit 1
    fi
fi

#Installing required packages for each distro
DISTRO=`cat /etc/*release | grep DISTRIB_ID | cut -d '=' -f 2`
FEDORA=`cat /etc/*release |  head -n 1 | cut -d ' ' -f 1`

if [ "$DISTRO" == "Ubuntu" ] || [ "$DISTRO" == "Pop" ] || [ "$DISTRO" == "LinuxMint" ];	then
	sudo apt-get install binutils-dev cmake fonts-freefont-ttf libsdl2-dev libsdl2-ttf-dev libspice-protocol-dev libfontconfig1-dev libx11-dev nettle-dev  wayland-protocols -y
elif [ "$DISTRO" == "Arch" ]; then
	sudo pacman -Syu binutils sdl2 sdl2_ttf libx11 libxpresent nettle fontconfig cmake spice-protocol make pkg-config gcc gnu-free-fonts
elif [ "$DISTRO" == "ArcoLinux" ]; then
	sudo pacman -Syu binutils sdl2 sdl2_ttf libx11 libxpresent nettle fontconfig cmake spice-protocol make pkg-config gcc gnu-free-fonts

elif [ "$DISTRO" == "ManjaroLinux" ]; then
	sudo pacman -Syu binutils sdl2 sdl2_ttf libx11 libxpresent nettle fontconfig cmake spice-protocol make pkg-config gcc gnu-free-fonts
elif [ "$FEDORA" == "Fedora" ]; then
	sudo dnf install cmake gcc gcc-c++ libglvnd-devel fontconfig-devel spice-protocol make nettle-devel \
        pkgconf-pkg-config binutils-devel libXi-devel libXinerama-devel libXcursor-devel \
        libXpresent-devel libxkbcommon-x11-devel wayland-devel wayland-protocols-devel \
        libXScrnSaver-devel libXrandr-devel dejavu-sans-mono-fonts libdecor-devel \
		pipewire-devel libsamplerate-devel
else
	echo "Unsupported distro"
	exit
fi

if ! command -v looking-glass-client >/dev/null 2>&1; then
	cd "$DIR" || exit 1
	wget https://looking-glass.io/artifact/stable/source -O looking_glass.tar.gz || exit 1
	mkdir -p looking_glass_source && tar -xf looking_glass.tar.gz -C looking_glass_source --strip-components=1
	if ! (cd looking_glass_source/client && mkdir -p build && cd build &&
		cmake -DCMAKE_INSTALL_PREFIX="$HOME/.local" .. &&
		make -j"$(nproc)" install); then
		echo "Building looking-glass-client failed." >&2
		exit 1
	fi
	rm -rf ./looking_glass.tar.gz
fi

mkdir -p "$(dirname "$TARGET")"
mkdir -p "$(dirname "$LAUNCHER_TARGET")"
mkdir -p "$(dirname "$ICON_TARGET")"
cp -f "$DIR/logo.svg" "$ICON_TARGET"
cp -f "$DIR/launch_vm.sh" "$LAUNCHER_TARGET"
cp -f "$DIR/fix_libvirt_nat.sh" "$BIN_DIR/fix-libvirt-nat"
# rsvg-convert -w 48 -h 48 "$ICON" -o "$ICON_TARGET.xmp"
# chmod 777 "$ICON_TARGET.xmp"

# black magic with rev: https://unix.stackexchange.com/a/617832
echo "
[Desktop Entry]
Name=Windows 11
Comment=Launch Windows 11 VM with Looking Glass
Exec=$LAUNCHER_TARGET
Icon=$(realpath $ICON_TARGET |rev| cut -d"." -f2- |rev)
Terminal=false
Type=Application
Categories=System;Emulator;
StartupNotify=true
" | tee $TARGET > /dev/null 2>&1

sudo usermod -aG libvirt,kvm "$(whoami)"
# Passwordless sudo configuration for virsh (optional)
echo "To allow passwordless VM start/shutdown, run:"
echo "sudo EDITOR=vim visudo"
echo "Then add the line:"
echo "$(whoami) ALL=(root) NOPASSWD: /usr/bin/virsh"

sudo mkdir -p "$HOOK_DIR/prepare/begin" "$HOOK_DIR/release/end"

sudo cp -f "$DIR/vm_start.sh"			"$HOOK_DIR/prepare/begin/10-asusd-vfio.sh"
sudo cp -f "$DIR/hugepages_start.sh"	"$HOOK_DIR/prepare/begin/20-reserve-hugepages.sh"
sudo cp -f "$DIR/vm_stop.sh"			"$HOOK_DIR/release/end/40-asusd-integrated.sh"
sudo cp -f "$DIR/hugepages_stop.sh"		"$HOOK_DIR/release/end/10-release-hugepages.sh"

sudo chmod +x "$HOOK_DIR/prepare/begin/"*.sh "$HOOK_DIR/release/end/"*.sh

# Memory reserved for the VM in MB, read by hugepages_start.sh. Set this to the
# VM's <memory> value (in MiB) if it differs from the default.
if ! sudo test -f "$HOOK_DIR/vm-vars.conf"; then
	echo 'VM_MEMORY=16384' | sudo tee "$HOOK_DIR/vm-vars.conf" > /dev/null
	echo "Wrote $HOOK_DIR/vm-vars.conf (VM_MEMORY=16384); adjust it to match the VM memory."
fi

# update grub driver loading
grep -q 'nvidia_drm.modeset=1' /etc/default/grub || \
	sudo sed -i 's/^\(GRUB_CMDLINE_LINUX_DEFAULT="[^"]*\)"/\1 splash rd.driver.blacklist=nouveau,nova_core modprobe.blacklist=nouveau,nova_core nvidia_drm.modeset=1"/' /etc/default/grub
grep -q 'GRUB_CMDLINE_LINUX_DEFAULT' /etc/default/grub || \
	echo 'GRUB_CMDLINE_LINUX_DEFAULT="splash rd.driver.blacklist=nouveau,nova_core modprobe.blacklist=nouveau,nova_core nvidia_drm.modeset=1"' | sudo tee -a /etc/default/grub > /dev/null

if [[ -f /boot/grub2/grub.cfg ]] && command -v grub2-mkconfig >/dev/null 2>&1; then
	sudo grub2-mkconfig -o /boot/grub2/grub.cfg
elif command -v update-grub >/dev/null 2>&1; then
	sudo update-grub
elif command -v grub-mkconfig >/dev/null 2>&1; then
	sudo grub-mkconfig -o /boot/grub/grub.cfg
else
	echo "Could not find a grub configuration tool; update the boot loader manually." >&2
fi

if command -v supergfxctl >/dev/null 2>&1; then
	supergfxctl -m Vfio
else
	echo "supergfxctl not found; set the graphics mode to VFIO manually." >&2
fi

echo "Setup complete! You can now launch Windows 11 via your application menu."

