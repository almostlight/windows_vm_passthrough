#!/bin/bash

DIR="$(dirname "$(realpath "$0")")"
VM_NAME=$(virsh -c qemu:///system list --all --name | grep -i "win" | head -n 1 | tr -d '[:space:]')

if [[ -z "$VM_NAME" ]]; then
    echo "No libvirt domain matching 'win' was found." >&2
    exit 1
fi

sudo touch /dev/shm/looking-glass
sudo chown "$(whoami)":kvm /dev/shm/looking-glass
sudo chmod 660 /dev/shm/looking-glass

# Logging setup
LOG_DIR="$HOME/.local/share/looking-glass-logs"
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/${VM_NAME}_lg.log"
# Launch function
launch() {
	if [[ -x "$DIR/fix-libvirt-nat" ]]; then
		"$DIR/fix-libvirt-nat"
	fi
	systemctl --user start pipewire wireplumber
	sudo virsh -c qemu:///system start "$VM_NAME" >/dev/null 2>&1 | tee -a "$LOG_FILE"
	virt-manager &
	# screen -dmS looking_glass \
	looking-glass-client -m KEY_RIGHTCTRL \
		wayland:fractionScale=no \
		win:dontUpscale=yes \
		&> "$LOG_FILE" &
}
# Launch
echo "Launching $VM_NAME at $(date) " | tee -a "$LOG_FILE"
launch
# Wait until VM is running (give up after ~60s instead of hanging forever)
for _ in $(seq 1 60); do
    if sudo virsh -c qemu:///system domstate "$VM_NAME" | grep -q running; then
        echo "VM $VM_NAME is running." | tee -a "$LOG_FILE"
        exit 0
    fi
    echo "Waiting for VM to run..."
    sleep 1
done

echo "VM $VM_NAME did not reach the running state within 60s; check $LOG_FILE." | tee -a "$LOG_FILE" >&2
exit 1
