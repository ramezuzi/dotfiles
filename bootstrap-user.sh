#!/usr/bin/env bash
# Install the CLI tools without sudo.
#
# Arch packages are installed into a private pacman root at
# ~/.local/archroot, and thin wrappers in ~/.local/bin point at them.
# The wrappers automatically defer to /usr/bin/<tool> once you install the
# real system package later, so this is safe to run before ./install.sh.
#
#   ./bootstrap-user.sh
#
# Needs: pacman, fakeroot, python3, git, curl, bsdtar (already on Arch).

set -euo pipefail

ROOT="$HOME/.local/archroot"
CACHE="$HOME/.cache/pacman-user"
BIN="$HOME/.local/bin"
export PATH="$BIN:$PATH"

log()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }

mkdir -p "$ROOT/var/lib" "$CACHE" "$BIN" \
  "$HOME/.local/share/zsh/plugins" "$HOME/.local/share/mpd/playlists" "$HOME/Music"

# ------------------------------------------------------- private pacman root ---
if [ ! -d "$ROOT/var/lib/pacman/local" ]; then
  log "Seeding a private pacman database"
  rm -rf "$ROOT/var/lib/pacman"
  cp -a /var/lib/pacman "$ROOT/var/lib/pacman"
fi

log "Installing packages into $ROOT (no sudo)"
fakeroot pacman -S --needed --noconfirm --noscriptlet --disable-sandbox \
  --root "$ROOT" --dbpath "$ROOT/var/lib/pacman" \
  --cachedir "$CACHE" --logfile "$ROOT/pacman.log" \
  chezmoi tree jq unzip man-db tealdeer github-cli 7zip imagemagick chafa \
  deno fnm go mpd mpc rmpc yazi tectonic \
  less wget curl git-delta tree-sitter-cli gum starship atuin fzf fd bat eza \
  zoxide fastfetch ripgrep lazygit

# ------------------------------------------------------------------ wrappers ---
log "Creating wrappers in $BIN"
mk() {
  local name="$1" target="$2" extra="${3:-}"
  cat > "$BIN/$name" <<EOF
#!/bin/sh
ROOT="\$HOME/.local/archroot"
for d in /usr/local/bin /usr/bin /usr/local/sbin /usr/sbin /bin /sbin; do
  if [ -x "\$d/$name" ]; then exec "\$d/$name" "\$@"; fi
done
export LD_LIBRARY_PATH="\$ROOT/usr/lib:\$ROOT/usr/lib/man-db\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}"
$extra
exec "\$ROOT/$target" "\$@"
EOF
  chmod +x "$BIN/$name"
}

for n in tree jq unzip tldr gh chafa deno fnm mpc mpd rmpc yazi ya tectonic chezmoi \
         less wget curl delta tree-sitter gum starship atuin fzf fd bat eza zoxide \
         fastfetch rg lazygit; do
  mk "$n" "usr/bin/$n"
done
for n in whatis apropos mandb catman lexgrog man-recode accessdb; do
  cat > "$BIN/$n" <<EOF
#!/bin/sh
ROOT="\$HOME/.local/archroot"
CONF="\$HOME/.config/man_db.conf"
for d in /usr/local/bin /usr/bin /usr/local/sbin /usr/sbin /bin /sbin; do
  if [ -x "\$d/$n" ]; then exec "\$d/$n" "\$@"; fi
done
export LD_LIBRARY_PATH="\$ROOT/usr/lib:\$ROOT/usr/lib/man-db\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}"
exec "\$ROOT/usr/bin/$n" -C "\$CONF" "\$@"
EOF
  chmod +x "$BIN/$n"
done
for n in magick convert identify mogrify montage composite compare conjure stream import display animate; do
  mk "$n" "usr/bin/$n" 'export MAGICK_CONFIGURE_PATH="$ROOT/etc/ImageMagick-7"'
done
mk 7z  usr/lib/7zip/7z  'export LD_LIBRARY_PATH="$ROOT/usr/lib/7zip:$LD_LIBRARY_PATH"'
mk 7za usr/lib/7zip/7za 'export LD_LIBRARY_PATH="$ROOT/usr/lib/7zip:$LD_LIBRARY_PATH"'
mk 7zr usr/lib/7zip/7zr 'export LD_LIBRARY_PATH="$ROOT/usr/lib/7zip:$LD_LIBRARY_PATH"'
mk go    usr/lib/go/bin/go    'export GOROOT="$ROOT/usr/lib/go"'
mk gofmt usr/lib/go/bin/gofmt 'export GOROOT="$ROOT/usr/lib/go"'

# man / manpath need a user manpath because /etc/man_db.conf is not writable.
cat > "$BIN/man" <<'EOF'
#!/bin/sh
ROOT="$HOME/.local/archroot"
CONF="$HOME/.config/man_db.conf"
for d in /usr/local/bin /usr/bin /usr/local/sbin /usr/sbin /bin /sbin; do
  if [ -x "$d/man" ]; then exec "$d/man" "$@"; fi
done
export LD_LIBRARY_PATH="$ROOT/usr/lib:$ROOT/usr/lib/man-db${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
case "$1" in
  -k|--apropos) shift; exec "$ROOT/usr/bin/apropos" -C "$CONF" "$@" ;;
  -f|--whatis)  shift; exec "$ROOT/usr/bin/whatis"  -C "$CONF" "$@" ;;
esac
exec "$ROOT/usr/bin/man" -C "$CONF" "$@"
EOF
cat > "$BIN/manpath" <<'EOF'
#!/bin/sh
ROOT="$HOME/.local/archroot"
CONF="$HOME/.config/man_db.conf"
export LD_LIBRARY_PATH="$ROOT/usr/lib:$ROOT/usr/lib/man-db${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$ROOT/usr/bin/man" -C "$CONF" --path
EOF
chmod +x "$BIN/man" "$BIN/manpath"

log "Building the user man database"
MANDIR="$HOME/.local/share/man"
MANCACHE="$HOME/.local/share/man-cache"
mkdir -p "$MANDIR" "$MANCACHE"
for d in /usr/share/man/man*; do
  ln -sfn "$d" "$MANDIR/$(basename "$d")"
done
grep -vE '^[[:space:]]*(MANDATORY_MANPATH|MANDB_MAP)' "$ROOT/etc/man_db.conf" \
  > "$HOME/.config/man_db.conf"
cat >> "$HOME/.config/man_db.conf" <<EOF
MANDATORY_MANPATH $MANDIR
MANDB_MAP $MANDIR $MANCACHE
EOF
LD_LIBRARY_PATH="$ROOT/usr/lib:$ROOT/usr/lib/man-db" \
  "$ROOT/usr/bin/mandb" -C "$HOME/.config/man_db.conf" -c >/dev/null 2>&1 || true

[ -x /usr/bin/zeditor ] && ln -sf /usr/bin/zeditor "$BIN/zed"

# --------------------------------------------------- upstream/AUR binaries ---
log "Installing upstream binaries (sesh, workmux, wtp, gum, herdr, bun, carapace)"
python3 - "$BIN" <<'PY'
import io, json, os, re, sys, tarfile, urllib.request, zipfile

BIN = sys.argv[1]

def api(url):
    req = urllib.request.Request(url, headers={"User-Agent": "dotfiles-bootstrap"})
    return json.load(urllib.request.urlopen(req, timeout=30))

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "dotfiles-bootstrap"})
    return urllib.request.urlopen(req, timeout=600).read()

def install_tar(repo, pattern, binaries):
    d = api(f"https://api.github.com/repos/{repo}/releases/latest")
    asset = next((a for a in d["assets"] if re.search(pattern, a["name"])), None)
    if not asset:
        print(f"  skip {repo}: no asset matching {pattern}")
        return
    tf = tarfile.open(fileobj=io.BytesIO(get(asset["browser_download_url"])), mode="r:gz")
    for member in tf.getmembers():
        base = os.path.basename(member.name)
        if base in binaries and member.isfile():
            dest = os.path.join(BIN, base)
            with open(dest, "wb") as fh:
                fh.write(tf.extractfile(member).read())
            os.chmod(dest, 0o755)
            print(f"  {repo}: {base}")

def install_zip(repo, pattern, binaries):
    d = api(f"https://api.github.com/repos/{repo}/releases/latest")
    asset = next((a for a in d["assets"] if re.search(pattern, a["name"])), None)
    if not asset:
        print(f"  skip {repo}: no asset matching {pattern}")
        return
    zf = zipfile.ZipFile(io.BytesIO(get(asset["browser_download_url"])))
    for name in zf.namelist():
        base = os.path.basename(name)
        if base in binaries and not name.endswith("/"):
            dest = os.path.join(BIN, base)
            with open(dest, "wb") as fh:
                fh.write(zf.read(name))
            os.chmod(dest, 0o755)
            print(f"  {repo}: {base}")

def install_raw(repo, pattern, binary):
    d = api(f"https://api.github.com/repos/{repo}/releases/latest")
    asset = next((a for a in d["assets"] if re.search(pattern, a["name"])), None)
    if not asset:
        print(f"  skip {repo}: no asset matching {pattern}")
        return
    dest = os.path.join(BIN, binary)
    with open(dest, "wb") as fh:
        fh.write(get(asset["browser_download_url"]))
    os.chmod(dest, 0o755)
    print(f"  {repo}: {binary}")

install_tar("joshmedeski/sesh", r"^sesh_Linux_x86_64\.tar\.gz$", {"sesh"})
install_tar("raine/workmux", r"^workmux-linux-amd64\.tar\.gz$", {"workmux"})
install_tar("satococoa/wtp", r"^wtp_.*_Linux_x86_64\.tar\.gz$", {"wtp"})
install_tar("charmbracelet/gum", r"^gum_.*_Linux_x86_64\.tar\.gz$", {"gum"})
install_zip("oven-sh/bun", r"^bun-linux-x64\.zip$", {"bun"})
install_tar("carapace-sh/carapace-bin", r"^carapace-bin_.*_linux_amd64\.tar\.gz$", {"carapace"})
install_raw("herdrdev/herdr", r"^herdr-linux-x86_64$", "herdr")
PY

# ------------------------------------------------------------- zsh-vi-mode ---
log "Installing zsh-vi-mode fallback"
if [ ! -d /usr/share/zsh/plugins/zsh-vi-mode ] \
   && [ ! -d "$HOME/.local/share/zsh/plugins/zsh-vi-mode" ]; then
  git clone --depth=1 https://github.com/jeffreytse/zsh-vi-mode.git \
    "$HOME/.local/share/zsh/plugins/zsh-vi-mode"
fi

# ------------------------------------------------------------- bun / neovim ---
if [ -x "$BIN/bun" ]; then
  mkdir -p "$HOME/.bun"
  "$BIN/bun" completions > "$HOME/.bun/_bun" 2>/dev/null || true
fi

if command -v tldr >/dev/null 2>&1; then
  log "Refreshing the tldr page cache"
  PATH="$BIN:$PATH" tldr --update >/dev/null 2>&1 || warn "Could not update the tldr cache"
fi

if command -v nvim >/dev/null 2>&1; then
  log "Installing Neovim plugins and Mason tools (includes gopls)"
  PATH="$BIN:$PATH" nvim --headless +qa || warn "vim.pack install reported an error"
  PATH="$BIN:$PATH" nvim --headless "+MasonToolsInstallSync" +qa \
    || warn "Mason install reported an error"
  PATH="$BIN:$PATH" nvim --headless "+lua require('sethy.plugins.native-build').ensure()" +qa \
    || warn "Native helper build reported an error"
fi

# ---------------------------------------------------------------------- mpd ---
if command -v systemctl >/dev/null 2>&1 && [ -x "$BIN/mpd" ]; then
  log "Enabling MPD user service"
  systemctl --user daemon-reload 2>/dev/null || true
  systemctl --user enable --now mpd.service 2>/dev/null \
    || warn "Start MPD later with: systemctl --user enable --now mpd"
fi

log "Done"
cat <<'EOF'

User-space tools are in ~/.local/bin and take priority over /usr/bin.
Once you run ./install.sh with sudo, the wrappers automatically hand off to
the real system packages.

Open a new terminal (or: exec zsh), then check:
  sesh --version && yazi --version && rmpc version && gopls version
EOF
