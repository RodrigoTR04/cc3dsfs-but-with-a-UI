#!/usr/bin/env bash
# Builds cc3dsfs-revamped-<version>-x86_64.AppImage from a release build.
#
#   linux/appimage.sh [path/to/cc3dsfs]
#
# Uses target/release/cc3dsfs when no binary is given. Build on an old
# distribution (the CI uses Debian Bookworm) so the AppImage runs on anything
# with glibc 2.36 or newer. Downloads linuxdeploy into target/appimage-tools
# the first time. OpenGL, Vulkan, Wayland and X11 libraries come from the host,
# so the GPU drivers and HDR work the same as with the tarball. libxkbcommon
# and libudev come from the host too: they read the host's keyboard and udev
# data, which an older bundled copy can't always parse.
#
# An AppImage can't install the udev rule that gives access to the capture
# boards; install linux/70-cc3dsfs-revamped.rules once by hand (see README).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BIN="${1:-$ROOT/target/release/cc3dsfs}"
ARCH="$(uname -m)"
VERSION="$(sed -n 's/^version = "\(.*\)"/\1/p' "$ROOT/Cargo.toml" | head -n1)"
WORK="$ROOT/target/appimage"
TOOLS="$ROOT/target/appimage-tools"
APPDIR="$WORK/AppDir"

[ -x "$BIN" ] || { echo "No binary at $BIN; run cargo build --release first" >&2; exit 1; }

mkdir -p "$TOOLS"
LINUXDEPLOY="$TOOLS/linuxdeploy-$ARCH.AppImage"
if [ ! -x "$LINUXDEPLOY" ]; then
    curl -fL -o "$LINUXDEPLOY.part" \
        "https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-$ARCH.AppImage"
    chmod +x "$LINUXDEPLOY.part"
    mv "$LINUXDEPLOY.part" "$LINUXDEPLOY"
fi

rm -rf "$WORK"
mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/share/icons/hicolor/256x256/apps" \
    "$APPDIR/usr/share/applications" "$APPDIR/usr/share/doc/cc3dsfs-revamped"
install -m 755 "$BIN" "$APPDIR/usr/bin/cc3dsfs-revamped"
install -m 644 "$ROOT/linux/cc3dsfs-revamped.desktop" "$APPDIR/usr/share/applications/"
install -m 644 "$ROOT/assets/icon.png" "$APPDIR/usr/share/icons/hicolor/256x256/apps/cc3dsfs-revamped.png"
install -m 644 "$ROOT/linux/70-cc3dsfs-revamped.rules" "$ROOT/LICENSE" "$ROOT/README.md" \
    "$APPDIR/usr/share/doc/cc3dsfs-revamped/"
cp -r "$ROOT/other licenses" "$APPDIR/usr/share/doc/cc3dsfs-revamped/"

cd "$WORK"
# Run linuxdeploy without FUSE, which containers and CI runners don't have.
APPIMAGE_EXTRACT_AND_RUN=1 NO_STRIP=1 ARCH="$ARCH" LDAI_OUTPUT="cc3dsfs-revamped-$VERSION-$ARCH.AppImage" \
    "$LINUXDEPLOY" --appdir "$APPDIR" \
    --executable "$APPDIR/usr/bin/cc3dsfs-revamped" \
    --desktop-file "$APPDIR/usr/share/applications/cc3dsfs-revamped.desktop" \
    --icon-file "$APPDIR/usr/share/icons/hicolor/256x256/apps/cc3dsfs-revamped.png" \
    --exclude-library 'libxkbcommon.so*' \
    --exclude-library 'libudev.so*' \
    --output appimage

echo "Built $WORK/cc3dsfs-revamped-$VERSION-$ARCH.AppImage"
