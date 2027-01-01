#!/usr/bin/env bash
# Build xterm from pinned upstream source with the local Nerd Font fix and
# install the binary into ~/.local/bin (or the destination given as $1).
set -euo pipefail

VERSION=414
SHA256=1c51b31fa05e07cc4d9f18d72b1ceb5cb7bebb6575118f99e6fe2539467ad2b4
URL="https://invisible-island.net/archives/xterm/xterm-$VERSION.tgz"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCHES_DIR="$HERE/patches"
DEST="${1:-$HOME/.local/bin/xterm}"

if ! command -v make >/dev/null 2>&1 || ! command -v gcc >/dev/null 2>&1; then
  echo "xterm build needs make and gcc (base-devel)." >&2
  exit 1
fi

tmp="$(mktemp -d "${TMPDIR:-/tmp}/xterm-build.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

cache="${XDG_CACHE_HOME:-$HOME/.cache}/xterm/xterm-$VERSION.tgz"
tarball="${XTERM_TARBALL:-$cache}"
if [ ! -f "$tarball" ]; then
  if [ -z "${XTERM_TARBALL:-}" ]; then
    mkdir -p "$(dirname "$cache")"
    if command -v curl >/dev/null 2>&1; then
      curl -fsSL "$URL" -o "$tarball.download"
    elif command -v wget >/dev/null 2>&1; then
      wget -qO "$tarball.download" "$URL"
    else
      echo "xterm build needs curl or wget to fetch xterm-$VERSION.tgz." >&2
      exit 1
    fi
    mv "$tarball.download" "$tarball"
  else
    echo "XTERM_TARBALL not found: $tarball" >&2
    exit 1
  fi
fi

if ! printf '%s  %s\n' "$SHA256" "$tarball" | sha256sum -c - >/dev/null 2>&1; then
  echo "xterm tarball checksum mismatch: $tarball" >&2
  if [ "$tarball" = "$cache" ]; then
    rm -f "$cache"
  fi
  exit 1
fi

tar -xzf "$tarball" -C "$tmp"
cd "$tmp/xterm-$VERSION"
for patch_file in "$PATCHES_DIR"/*.diff; do
  patch -p1 --forward < "$patch_file"
done

if ! ./configure \
  --prefix=/usr \
  --libdir=/etc \
  --mandir=/usr/share/man \
  --with-app-defaults=/usr/share/X11/app-defaults/ \
  --with-x \
  --disable-full-tgetent \
  --disable-imake \
  --enable-ansi-color \
  --enable-88-color \
  --enable-256-color \
  --enable-broken-osc \
  --enable-broken-st \
  --enable-load-vt-fonts \
  --enable-i18n \
  --enable-wide-chars \
  --enable-doublechars \
  --enable-warnings \
  --enable-tcap-query \
  --enable-logging \
  --enable-dabbrev \
  --enable-freetype \
  --enable-luit \
  --enable-mini-luit \
  --enable-narrowproto \
  --enable-exec-xterm \
  --enable-sixel-graphics \
  --enable-regis-graphics \
  --enable-block-select \
  --with-tty-group=tty \
  --with-utempter > "$tmp/configure.log" 2>&1; then
  tail -40 "$tmp/configure.log" >&2
  exit 1
fi

sed -i '/^LIBS\s*=/ s/$/ -lfreetype/' Makefile
jobs="${JOBS:-$(nproc 2>/dev/null || echo 2)}"
if ! make -j"$jobs" > "$tmp/make.log" 2>&1; then
  tail -60 "$tmp/make.log" >&2
  exit 1
fi

install -Dm755 xterm "$DEST"
printf 'Installed patched xterm %s -> %s\n' "$VERSION" "$DEST"
