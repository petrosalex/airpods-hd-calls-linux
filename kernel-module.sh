#!/bin/bash
# kernel-module.sh build|install|remove [kernel release, default: the running one]
# Builds bluetooth.ko from the matching Ubuntu kernel source plus one line, and puts it in updates/.
# The original module stays where it is and is used again after "remove".
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; DEST="${DEST:-$HOME/.local/lib/pipewire-aac-eld}"
CMD="${1:-}"; K="${2:-$(uname -r)}"; KO="$DEST/kmod/bluetooth-$K.ko"
build() {
  [ -s "$KO" ] && return
  local v s t; v=$(dpkg-query -W -f='${Version}' "linux-modules-$K"); s="linux-source-${K%%-*}"
  t=$(mktemp -d); trap "rm -rf '$t'" EXIT; cd "$t"
  apt-get download "$s=$v"; dpkg-deb -x ./*.deb deb; mkdir src
  tar xf "$(find deb -name '*.tar.*' | head -1)" -C src --strip-components=1 --wildcards '*/net/bluetooth/*'
  patch -d src -p1 < "$HERE/patches/linux-bluetooth-esco-t2-effort1.patch"
  make -s -j"$(nproc)" -C "/lib/modules/$K/build" M="$t/src/net/bluetooth" modules
  mkdir -p "$DEST/kmod"; cp src/net/bluetooth/bluetooth.ko "$KO"
  modinfo -F srcversion "$KO" >> "$DEST/KERNEL"
}
case "$CMD" in
  build) build; echo "built $KO" ;;
  install) build; sudo install -D -m644 "$KO" "/lib/modules/$K/updates/bluetooth.ko"; sudo depmod "$K"
    echo "after a reboot: $(modinfo -k "$K" -F filename bluetooth)" ;;
  remove) sudo rm -f "/lib/modules/$K/updates/bluetooth.ko"; sudo depmod "$K"; echo "removed, reboot to get the original module back" ;;
  *) sed -n 2,4p "$0"; exit 1 ;;
esac
