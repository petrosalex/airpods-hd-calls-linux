#!/bin/bash
# Build the PipeWire Bluetooth plugins with the AAC-ELD call codec from the sources of the
# installed Ubuntu package, in a throwaway container. System files are not touched.
set -euo pipefail
cd "$(dirname "$0")"
DEST="${DEST:-$HOME/.local/lib/pipewire-aac-eld}"
VER=$(dpkg-query -W -f='${Version}' libspa-0.2-bluetooth)
REL=$(. /etc/os-release; echo "$VERSION_ID")
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
echo "PipeWire $VER, Ubuntu $REL"
"${CONTAINER:-docker}" run --rm -i --memory 4g -e VER="$VER" -e OWNER="$(id -u):$(id -g)" \
  -v "$PWD/patches/pipewire-hfp-aac-eld.patch:/eld.patch:ro" -v "$TMP:/out" "ubuntu:$REL" bash -s <<'IN'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/ubuntu.sources
apt-get update -qq
apt-get install -y -qq --no-install-recommends dpkg-dev meson ninja-build gcc g++ pkg-config patch ca-certificates \
  libbluetooth-dev libdbus-1-dev libglib2.0-dev libsbc-dev liblc3-dev libfdk-aac-dev libfreeaptx-dev \
  libldacbt-enc-dev libldacbt-abr-dev libopus-dev libusb-1.0-0-dev libmm-glib-dev libudev-dev >/tmp/apt.log 2>&1 || { tail -20 /tmp/apt.log; exit 1; }
cd /tmp; apt-get source -qq "pipewire=$VER" >/tmp/src.log 2>&1 || { tail -20 /tmp/src.log; exit 1; }
cd pipewire-*/
patch -p1 < /eld.patch
meson setup b --buildtype=release --prefix=/usr --libdir="lib/$(gcc -print-multiarch)" -Dauto_features=disabled \
  -Dsession-managers=[] -Dspa-plugins=enabled -Ddbus=enabled -Dudev=enabled -Dlibusb=enabled -Dopus=enabled \
  -Dbluez5=enabled -Dbluez5-backend-native-mm=enabled -Dbluez5-backend-hsp-native=enabled -Dbluez5-backend-hfp-native=enabled \
  -Dbluez5-codec-aac=enabled -Dbluez5-codec-aptx=enabled -Dbluez5-codec-lc3=enabled \
  -Dbluez5-codec-ldac=enabled -Dbluez5-codec-opus=enabled -Dbluez5-codec-g722=enabled >/tmp/meson.log 2>&1 || { tail -30 /tmp/meson.log; exit 1; }
T=$(ninja -C b -t targets all | grep -oE '^spa/plugins/bluez5/[^/:]+\.so' | sort -u)
ninja -C b $T >/tmp/ninja.log 2>&1 || { tail -30 /tmp/ninja.log; exit 1; }
mkdir -p /out/bluez5; for t in $T; do install -m644 "b/$t" /out/bluez5/; done
strip --strip-unneeded /out/bluez5/*.so; chown -R "$OWNER" /out
IN
test -s "$TMP/bluez5/libspa-codec-bluez5-hfp-aac-a256.so"
rm -rf "$DEST/spa-0.2"; mkdir -p "$DEST/spa-0.2"; cp -r "$TMP/bluez5" "$DEST/spa-0.2/"; echo "$VER" > "$DEST/VERSION"
echo "plugins are in $DEST/spa-0.2"
