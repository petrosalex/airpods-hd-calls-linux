#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./build-pipewire.sh
./kernel-module.sh install
install -Dm755 check.sh "$HOME/.local/lib/pipewire-aac-eld/check.sh"
U="$HOME/.config/systemd/user/wireplumber.service.d"; mkdir -p "$U"
cat > "$U/aac-eld.conf" <<'C'
[Service]
ExecStartPre=-%h/.local/lib/pipewire-aac-eld/check.sh
EnvironmentFile=-%t/pipewire-aac-eld.env
C
systemctl --user daemon-reload
echo "Done. Reboot to load the patched module."
