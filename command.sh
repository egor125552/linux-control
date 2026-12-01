#!/usr/bin/env bash
set -euo pipefail

PUBKEY='ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIMiKS3t98ilOGaQOqYvF1ZufgjSQIxDR2ypBgXZmofZ egor-bulbam-linux-test'

install_key_for_user() {
  local target_user="$1"
  local home_dir
  home_dir="$(getent passwd "$target_user" | cut -d: -f6 || true)"
  if [[ -z "$home_dir" || ! -d "$home_dir" ]]; then
    return 0
  fi
  mkdir -p "$home_dir/.ssh"
  touch "$home_dir/.ssh/authorized_keys"
  if ! grep -qF "$PUBKEY" "$home_dir/.ssh/authorized_keys"; then
    printf '%s\n' "$PUBKEY" >> "$home_dir/.ssh/authorized_keys"
  fi
  chmod 700 "$home_dir/.ssh"
  chmod 600 "$home_dir/.ssh/authorized_keys"
  chown -R "$target_user":"$target_user" "$home_dir/.ssh" 2>/dev/null || chown -R "$target_user" "$home_dir/.ssh"
  echo "Installed SSH key for user: $target_user ($home_dir)"
}

install_key_for_user root
if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
  install_key_for_user "$SUDO_USER"
fi

echo "=== SSHD CONFIG ==="
systemctl is-active ssh || systemctl is-active sshd || true
ss -tlnp 2>/dev/null | grep -E 'sshd|:22\b' || true
sshd -T 2>/dev/null | grep -iE '^(port|permitrootlogin|pubkeyauthentication|allowusers)' || true

echo "=== SYSTEM ==="
echo "SUDO_USER=${SUDO_USER:-none}"
uname -a
nproc
free -h
df -h /

echo "=== TOOLS ==="
for bin in ip tc python3 pip3 node npm ffmpeg chromium chromium-browser google-chrome firefox curl git; do
  if command -v "$bin" >/dev/null 2>&1; then
    echo "HAS $bin: $(command -v "$bin")"
  fi
done
