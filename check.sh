#!/bin/bash
# Runs before WirePlumber. Enables the plugins only if PipeWire is the version they were built for and
# the patched kernel module is loaded. Otherwise calls use the stock mSBC instead of being silent.
L="$HOME/.local/lib/pipewire-aac-eld"; ENV="$XDG_RUNTIME_DIR/pipewire-aac-eld.env"
: > "$ENV"
[ "$(dpkg-query -W -f='${Version}' libspa-0.2-bluetooth)" = "$(cat "$L/VERSION" 2>/dev/null)" ] || { echo "PipeWire was updated, rebuild needed: calls use mSBC"; exit 0; }
grep -qxF "$(cat /sys/module/bluetooth/srcversion 2>/dev/null)" "$L/KERNEL" 2>/dev/null || { echo "bluetooth module is not patched: calls use mSBC"; exit 0; }
echo "SPA_PLUGIN_DIR=$L/spa-0.2:$(dirname "$(dpkg -L libspa-0.2-bluetooth | grep -m1 '/bluez5$')")" > "$ENV"
echo "AAC-ELD 64 kHz calls enabled"
