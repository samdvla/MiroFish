#!/usr/bin/env bash
#
# create-claude-vm.sh — run this ON the Proxmox host (saxm or samx) as root.
#
# Creates an Ubuntu 24.04 cloud-init VM with Node.js, tmux, and Claude Code
# pre-installed, so you can SSH in and keep Claude Code sessions alive in
# tmux even after you close your laptop.
#
# Usage (all settings overridable via env vars):
#   bash create-claude-vm.sh
#   VMID=9101 STORAGE=local-zfs BRIDGE=vmbr0 bash create-claude-vm.sh
#
set -euo pipefail

VMID="${VMID:-9100}"
VMNAME="${VMNAME:-claude-code}"
STORAGE="${STORAGE:-local-lvm}"        # VM disk storage (must support disk images)
SNIPPET_STORAGE="${SNIPPET_STORAGE:-local}"  # storage with 'snippets' content type
BRIDGE="${BRIDGE:-vmbr0}"
CORES="${CORES:-4}"
MEMORY_MB="${MEMORY_MB:-8192}"
DISK_SIZE="${DISK_SIZE:-40G}"
CIUSER="${CIUSER:-claude}"
SSH_KEY_FILE="${SSH_KEY_FILE:-/root/.ssh/id_rsa.pub}"
IMG_URL="https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
IMG_FILE="/var/lib/vz/template/iso/noble-server-cloudimg-amd64.img"

if ! command -v qm >/dev/null 2>&1; then
  echo "ERROR: 'qm' not found. Run this script on the Proxmox host itself." >&2
  exit 1
fi

if qm status "$VMID" >/dev/null 2>&1; then
  echo "ERROR: VMID $VMID already exists. Set VMID=<other id> and re-run." >&2
  exit 1
fi

if [[ ! -f "$SSH_KEY_FILE" ]]; then
  echo "No SSH public key at $SSH_KEY_FILE — generating one for root@$(hostname)..."
  ssh-keygen -t ed25519 -N "" -f "${SSH_KEY_FILE%.pub}"
fi

echo "==> Downloading Ubuntu 24.04 cloud image (skipped if already present)..."
mkdir -p "$(dirname "$IMG_FILE")"
if [[ ! -f "$IMG_FILE" ]]; then
  wget -O "$IMG_FILE" "$IMG_URL"
fi

echo "==> Writing cloud-init vendor snippet (installs Node.js, tmux, Claude Code)..."
SNIPPET_DIR="/var/lib/vz/snippets"
mkdir -p "$SNIPPET_DIR"
cat > "$SNIPPET_DIR/claude-vendor.yaml" <<'EOF'
#cloud-config
package_update: true
packages:
  - qemu-guest-agent
  - tmux
  - git
  - curl
  - ca-certificates
runcmd:
  - systemctl enable --now qemu-guest-agent
  # Node.js 22 LTS from NodeSource
  - curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
  - apt-get install -y nodejs
  # Claude Code, installed globally
  - npm install -g @anthropic-ai/claude-code
  # Auto-attach a persistent tmux session on SSH login (Ctrl-b d to detach)
  - |
    cat > /etc/profile.d/tmux-autostart.sh <<'PROFILE'
    if command -v tmux >/dev/null 2>&1 && [ -n "$SSH_CONNECTION" ] && [ -z "$TMUX" ] && [[ $- == *i* ]]; then
      tmux new-session -A -s main
    fi
    PROFILE
EOF

echo "==> Creating VM $VMID ($VMNAME)..."
qm create "$VMID" \
  --name "$VMNAME" \
  --ostype l26 \
  --cores "$CORES" \
  --cpu host \
  --memory "$MEMORY_MB" \
  --net0 "virtio,bridge=$BRIDGE" \
  --agent enabled=1 \
  --scsihw virtio-scsi-pci

echo "==> Importing cloud image as the VM disk..."
qm importdisk "$VMID" "$IMG_FILE" "$STORAGE"
qm set "$VMID" --scsi0 "$STORAGE:vm-$VMID-disk-0"
qm disk resize "$VMID" scsi0 "$DISK_SIZE"

echo "==> Attaching cloud-init drive and configuring..."
qm set "$VMID" --ide2 "$STORAGE:cloudinit"
qm set "$VMID" --boot order=scsi0
qm set "$VMID" --serial0 socket --vga serial0
qm set "$VMID" --ciuser "$CIUSER"
qm set "$VMID" --ipconfig0 ip=dhcp
qm set "$VMID" --sshkeys "$SSH_KEY_FILE"
qm set "$VMID" --cicustom "vendor=$SNIPPET_STORAGE:snippets/claude-vendor.yaml"

echo "==> Starting VM..."
qm start "$VMID"

echo
echo "VM $VMID ($VMNAME) is booting. First boot installs packages; give it 2-4 minutes."
echo
echo "Find its IP with:   qm guest cmd $VMID network-get-interfaces"
echo "  (or check your router's DHCP leases / the VM's serial console: qm terminal $VMID)"
echo
echo "Then from your laptop:"
echo "  ssh $CIUSER@<vm-ip>     # drops you straight into the persistent tmux session"
echo "  claude                  # first run will walk you through login"
echo
echo "Detach with Ctrl-b d — Claude Code keeps running after you disconnect."
