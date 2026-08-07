# Persistent Claude Code VM on Proxmox (saxm / samx)

A one-script setup that creates an always-on VM with Claude Code inside, so
sessions survive closing your laptop. You SSH into the VM, land in a
persistent `tmux` session, run `claude`, and detach whenever — the session
keeps running on the Proxmox host.

## Why this works

Claude Code runs *inside the VM*, not on your laptop. Your laptop is just a
window into it via SSH + tmux. Close the lid, lose Wi-Fi, reboot — reconnect
later and `tmux` drops you right back where you left off.

## One-time setup

1. Open a shell on the Proxmox host (`saxm` or `samx`) — either SSH as root
   or use the web UI: **Datacenter → node → Shell**.

2. Copy `create-claude-vm.sh` onto the host and run it:

   ```bash
   bash create-claude-vm.sh
   ```

   Defaults: VMID `9100`, name `claude-code`, 4 cores, 8 GB RAM, 40 GB disk,
   storage `local-lvm`, bridge `vmbr0`, user `claude`. Override any of them:

   ```bash
   VMID=9101 STORAGE=local-zfs CORES=8 MEMORY_MB=16384 bash create-claude-vm.sh
   ```

   The script downloads the Ubuntu 24.04 cloud image, creates a cloud-init
   VM, and on first boot automatically installs Node.js 22, `tmux`, `git`,
   the QEMU guest agent, and Claude Code (`@anthropic-ai/claude-code`).
   It uses the SSH public key at `/root/.ssh/id_rsa.pub` on the host
   (generated if missing) — set `SSH_KEY_FILE=/path/to/your_key.pub` to use
   your laptop's key instead (recommended, so you can SSH straight from your
   laptop).

3. Wait 2–4 minutes for first boot, then find the VM's IP:

   ```bash
   qm guest cmd 9100 network-get-interfaces
   ```

   Consider pinning that MAC to a static DHCP lease in your router so the IP
   never changes.

## Daily use

```bash
ssh claude@<vm-ip>     # auto-attaches the persistent tmux session "main"
claude                 # start (or resume) Claude Code; first run prompts login
```

- **Detach** (leave everything running): `Ctrl-b` then `d`
- **Reconnect later**: just `ssh claude@<vm-ip>` again — you're back in the
  same session
- **Resume a past Claude Code conversation**: `claude --resume`
- **Multiple parallel sessions**: `tmux new -s work2` for a second window
  into another task

## From your phone (laptop closed, off, or in another country)

The VM never depends on your laptop — your phone connects straight to it:

1. **One-time:** install Tailscale inside the VM and on your phone, and log
   both into the same tailnet:

   ```bash
   # inside the VM
   curl -fsSL https://tailscale.com/install.sh | sh
   sudo tailscale up
   ```

   Now the VM has a stable Tailscale IP/hostname reachable from anywhere,
   with no router port-forwarding.

2. **One-time:** install an SSH app on your phone — Termius (iOS/Android)
   or Blink (iOS) — and add a connection to `claude@<tailscale-ip>` with
   your SSH key.

3. **Daily:** tap the connection. You land in the persistent `main` tmux
   session — anything already running is right there. To start a *new*
   session alongside it: `Ctrl-b c` for a new window (or
   `tmux new -s another` for a separate session), then run `claude`.

Everything keeps running when you close the app; reconnect from phone or
laptop later and it's all still there.

## Notes

- **From outside your LAN**: the VM is only reachable on your home network.
  Use Tailscale (`curl -fsSL https://tailscale.com/install.sh | sh` inside
  the VM) or your existing VPN/WireGuard to reach it remotely.
- **Auto-start with the host**: `qm set 9100 --onboot 1` so the VM comes
  back up if the Proxmox host reboots.
- **Snippets storage**: the script writes the cloud-init snippet to
  `/var/lib/vz/snippets`. If the `local` storage doesn't have the
  *Snippets* content type enabled, enable it under
  **Datacenter → Storage → local → Content**, or set
  `SNIPPET_STORAGE=<storage-with-snippets>`.
- An LXC container would be lighter-weight than a VM and works fine for
  Claude Code too — but a VM gives cleaner isolation and easier snapshots
  (`qm snapshot 9100 clean-state`), which is handy before letting an agent
  loose on something.
