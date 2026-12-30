#!/bin/bash
cd "$(dirname "$0")"
rm -f "$HOME/.config/systemd/user/wireplumber.service.d/aac-eld.conf"
systemctl --user daemon-reload
for k in /lib/modules/*/updates/bluetooth.ko; do [ -e "$k" ] && k="${k#/lib/modules/}" && ./kernel-module.sh remove "${k%%/*}"; done
rm -rf "$HOME/.local/lib/pipewire-aac-eld"
systemctl --user restart wireplumber
