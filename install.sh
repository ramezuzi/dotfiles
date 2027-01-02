#!/usr/bin/env bash
# Install the Arch Linux port of these dotfiles.
#
#   ./install.sh                # packages (paru + AUR) and dotfiles
#   ./install.sh --no-packages  # only apply dotfiles
#   ./install.sh --no-dotfiles  # only install packages
#   ./install.sh --no-aur       # skip paru and the AUR packages
#
# Run as your normal user, not root: this script calls sudo itself.

set -euo pipefail

# Prefer user-space fallbacks installed by bootstrap-user.sh.
export PATH="$HOME/.local/bin:$PATH"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DO_PACKAGES=1
DO_DOTFILES=1
DO_AUR=1

for arg in "$@"; do
  case "$arg" in
    --no-packages) DO_PACKAGES=0 ;;
    --no-dotfiles) DO_DOTFILES=0 ;;
    --no-aur)      DO_AUR=0 ;;
    --no-stow)     DO_DOTFILES=0 ;; # kept as an alias for older notes
    -h|--help)
      sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

if [ "$EUID" -eq 0 ]; then
  echo "Run ./install.sh as your normal user; it calls sudo where needed." >&2
  exit 1
fi

log()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }

# ---------------------------------------------------------------- packages ---
# Everything the shell, terminals, Neovim, tmux, MPD and the helper scripts
# call at runtime. pacman pulls each package's own dependencies in.
PACMAN_PKGS=(
  # shell, prompt, history, version managers
  zsh zsh-autosuggestions zsh-syntax-highlighting starship atuin fnm
  # CLI tools used by zsh / tmux / scripts / Neovim
  fzf fd bat eza zoxide fastfetch ripgrep less man-db tealdeer
  github-cli git-delta git lazygit superfile yazi tree gum jq unzip wget curl openssh
  wl-clipboard xdg-utils chezmoi
  # editors, terminals, multiplexer
  neovim neovide opencode zed tmux
  alacritty ghostty kitty wezterm
  # music
  mpd mpc rmpc
  # audio stack (MPD output, herdr status, fzf audio/mic switchers)
  pipewire pipewire-pulse pipewire-alsa pipewire-jack wireplumber
  libpulse gst-plugin-pipewire
  # media, documents, archives
  chafa imagemagick ffmpeg poppler 7zip tectonic tree-sitter-cli
  zathura zathura-pdf-poppler libsynctex
  # language runtimes and build tools for LSPs, Treesitter and AUR builds
  base-devel go rust nodejs npm python python-pip deno
  # fonts and icons (Ghostty, Kitty, terminals, Neovim)
  ttf-jetbrains-mono-nerd ttf-iosevka-nerd ttf-nerd-fonts-symbols ttf-nerd-fonts-symbols-mono
  noto-fonts noto-fonts-emoji
  # desktop session: ly login manager, portals, brightness tools
  ly polkit xdg-desktop-portal xdg-desktop-portal-gtk
  ddcutil brightnessctl
  # ratspace: Wayland desktop runtime libs and X11 app support in sessions
  libseat xorg-xwayland xwayland-satellite
  # X11/DWM/sxwm sessions (dwm, st, sxwm and patched xterm are built by this script)
  xorg-server xorg-xinit xorg-xrdb xorg-xprop xorg-xset xorg-xsetroot
  xorg-setxkbmap xorg-xrandr xorg-server-xephyr xorg-xinput
  libx11 libxi libxinerama libxcursor libxfixes libxft freetype2 fontconfig harfbuzz pkgconf
  xterm dmenu polybar picom rofi dunst feh nsxiv nautilus i3lock
  xdotool wmctrl playerctl pavucontrol htop
)

# AUR packages used by the configs (plus paru itself, bootstrapped below).
AUR_PKGS=(
  sesh-bin workmux-bin herdr-bin zsh-vi-mode
  bun-bin wtp-bin carapace-bin fzf-tab
)

install_paru() {
  if command -v paru >/dev/null 2>&1; then
    return 0
  fi

  log "Installing paru (AUR helper, no yay needed)"
  local tmp
  tmp="$(mktemp -d)"

  # paru-bin ships the prebuilt release binary, so no Rust build is needed.
  if git clone --depth=1 https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"; then
    if ( cd "$tmp/paru-bin" && makepkg -si --noconfirm ); then
      rm -rf "$tmp"
      if command -v paru >/dev/null 2>&1; then
        return 0
      fi
    fi
  fi

  warn "paru-bin failed; building paru from source instead"
  rm -rf "$tmp"
  tmp="$(mktemp -d)"
  if git clone --depth=1 https://aur.archlinux.org/paru.git "$tmp/paru"; then
    ( cd "$tmp/paru" && makepkg -si --noconfirm ) || true
  fi
  rm -rf "$tmp"
  command -v paru >/dev/null 2>&1
}

if (( DO_PACKAGES )); then
  log "Installing repository packages"
  sudo pacman -S --needed --noconfirm "${PACMAN_PKGS[@]}"

  if (( DO_AUR )); then
    if install_paru; then
      log "Installing AUR packages"
      for pkg in "${AUR_PKGS[@]}"; do
        paru -S --needed --noconfirm "$pkg" \
          || warn "Could not install $pkg (retry later with: paru -S $pkg)"
      done
    else
      warn "Could not install paru. Install it, then re-run: ./install.sh --no-packages"
      warn "AUR packages still missing: ${AUR_PKGS[*]}"
    fi
  fi

  if command -v ly >/dev/null 2>&1; then
    log "Enabling ly display manager on tty1"
    sudo systemctl enable ly@tty1.service 2>/dev/null \
      || warn "Could not enable ly@tty1.service (run: sudo systemctl enable ly@tty1.service)"
  fi
fi

# -------------------------------------------------------------- user setup ---
log "Creating runtime directories"
mkdir -p \
  "$HOME/.local/bin" \
  "$HOME/.local/share/mpd/playlists" \
  "$HOME/.local/share/tmux/plugins" \
  "$HOME/.config" "$HOME/.config/systemd/user" \
  "$HOME/Music" "$HOME/Projects" "$HOME/dev" "$HOME/Documents" \
  "$HOME/Pictures/Wallpapers" "$HOME/Pictures/fastfetch"

log "Installing Oh My Zsh (if missing)"
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
fi

log "Installing tmux plugin manager (tpm)"
if [ ! -d "$HOME/.local/share/tmux/plugins/tpm" ]; then
  git clone --depth=1 https://github.com/tmux-plugins/tpm \
    "$HOME/.local/share/tmux/plugins/tpm"
fi

log "Installing zsh-vi-mode fallback (if the AUR package is missing)"
if [ ! -d /usr/share/zsh/plugins/zsh-vi-mode ] \
   && [ ! -d "$HOME/.local/share/zsh/plugins/zsh-vi-mode" ]; then
  git clone --depth=1 https://github.com/jeffreytse/zsh-vi-mode.git \
    "$HOME/.local/share/zsh/plugins/zsh-vi-mode"
fi

log "Installing fzf-tab fallback (if the AUR package is missing)"
if [ ! -f /usr/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh ] \
   && [ ! -f "$HOME/.local/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh" ]; then
  git clone --depth=1 https://github.com/Aloxaf/fzf-tab.git \
    "$HOME/.local/share/zsh/plugins/fzf-tab"
fi

# hachikuji ships no x86_64 Linux release, so the helper is built from source
# with cargo; the platform-independent spec index and zsh plugin come from the
# pinned release archive. The source is patched (hachikuji/v1.1.2-icons.patch)
# to give every command, file, folder and generator its own Nerd Font icon.
# Its popup colors are overridden in ~/.config/zsh.
log "Installing hachikuji (IDE-style zsh completion popup)"
HK_VERSION=1.1.2
HK_DIR="$HOME/.local/share/hachikuji"
HK_ICONS_MARK="$HK_DIR/icons-patch-v1"
if [ ! -x "$HOME/.local/bin/hachikuji" ] \
   || [ ! -f "$HK_ICONS_MARK" ] \
   || [ ! -f "$HK_DIR/hachikuji.zsh" ] \
   || [ ! -f "$HK_DIR/specs.idx" ]; then
  hk_tmp="$(mktemp -d)"
  if [ ! -f "$HK_DIR/hachikuji.zsh" ] \
     || [ ! -f "$HK_DIR/specs.idx" ]; then
    if curl -fsSL "https://github.com/glpecile/hachikuji/releases/download/v$HK_VERSION/hachikuji-$HK_VERSION-aarch64-unknown-linux-gnu.tar.gz" \
      | tar --warning=no-unknown-keyword -xzf - -C "$hk_tmp" 2>/dev/null; then
      install -d "$HK_DIR"
      install -m 644 "$hk_tmp"/hachikuji-*/share/hachikuji/{specs.idx,hachikuji.zsh,FIG-LICENSE} \
        "$HK_DIR/"
    else
      warn "Could not download hachikuji release files"
    fi
  fi
  if [ ! -x "$HOME/.local/bin/hachikuji" ] || [ ! -f "$HK_ICONS_MARK" ]; then
    if command -v cargo >/dev/null 2>&1; then
      log "Building hachikuji $HK_VERSION from source (with Nerd Font icons)"
      if git clone --depth 1 --branch "v$HK_VERSION" \
          https://github.com/glpecile/hachikuji.git "$hk_tmp/src" >/dev/null 2>&1 \
        && git -C "$hk_tmp/src" apply --whitespace=nowarn "$REPO_DIR/hachikuji/v$HK_VERSION-icons.patch" \
        && (cd "$hk_tmp/src" && cargo build --release --locked); then
        install -Dm755 "$hk_tmp/src/target/release/hachikuji" "$HOME/.local/bin/hachikuji"
        mkdir -p "$HK_DIR"
        touch "$HK_ICONS_MARK"
      else
        warn "Could not build hachikuji; install rust/cargo, then rerun ./install.sh"
      fi
    else
      warn "cargo is missing; cannot build hachikuji (zsh skips the popup without it)"
    fi
  fi
  rm -rf "$hk_tmp"
fi

# lazyfile is no longer in the AUR. Install the pinned upstream Linux release
# into ~/.local/bin, with a cargo build from the same tag as a fallback.
log "Installing lazyfile (terminal file manager)"
LF_VERSION=0.2.0
if ! command -v lazyfile >/dev/null 2>&1; then
  lf_tmp="$(mktemp -d)"
  lf_asset="lazyfile-linux-x86_64"
  lf_url="https://github.com/pixtur/lazyfile/releases/download/v$LF_VERSION/$lf_asset"
  if [ "$(uname -m)" = "x86_64" ] \
     && curl -fsSL "$lf_url" -o "$lf_tmp/$lf_asset" \
     && [ -s "$lf_tmp/$lf_asset" ]; then
    install -Dm755 "$lf_tmp/$lf_asset" "$HOME/.local/bin/lazyfile"
  elif command -v cargo >/dev/null 2>&1; then
    log "Release download unavailable; building lazyfile $LF_VERSION from source"
    if git clone --depth 1 --branch "v$LF_VERSION" \
        https://github.com/pixtur/lazyfile.git "$lf_tmp/src" >/dev/null 2>&1 \
      && (cd "$lf_tmp/src" && cargo build --release --locked); then
      install -Dm755 "$lf_tmp/src/target/release/lazyfile" "$HOME/.local/bin/lazyfile"
    else
      warn "Could not build lazyfile; install rust/cargo, then rerun ./install.sh"
    fi
  else
    warn "Could not download lazyfile; cargo is missing for the source fallback"
  fi
  rm -rf "$lf_tmp"
fi

# ratspace is not in the AUR. Install the pinned upstream release binary into
# ~/.local/bin, with a cargo build from the same tag as a fallback. The release
# binary needs the libseat/libinput/PAM runtime libraries (installed above) and
# xwayland-satellite for X11 apps inside sessions.
log "Installing ratspace (programmable Wayland desktop)"
RS_VERSION=0.6.0
if [ ! -x "$HOME/.local/bin/ratspace" ] \
   || [ "$("$HOME/.local/bin/ratspace" --version 2>/dev/null | awk 'NR==1{print $2}')" != "$RS_VERSION" ]; then
  rs_tmp="$(mktemp -d)"
  rs_url="https://github.com/orhun/ratspace/releases/download/v$RS_VERSION/ratspace-linux-x86_64.tar.gz"
  if [ "$(uname -m)" = "x86_64" ] \
     && curl -fsSL "$rs_url" -o "$rs_tmp/ratspace.tar.gz" \
     && tar -xzf "$rs_tmp/ratspace.tar.gz" -C "$rs_tmp" ratspace 2>/dev/null \
     && [ -x "$rs_tmp/ratspace" ]; then
    install -Dm755 "$rs_tmp/ratspace" "$HOME/.local/bin/ratspace"
  elif command -v cargo >/dev/null 2>&1; then
    log "Release download unavailable; building ratspace $RS_VERSION from source"
    if git clone --depth 1 --branch "v$RS_VERSION" \
        https://github.com/orhun/ratspace.git "$rs_tmp/src" >/dev/null 2>&1 \
      && (cd "$rs_tmp/src" && cargo build --release --locked); then
      install -Dm755 "$rs_tmp/src/target/release/ratspace" "$HOME/.local/bin/ratspace"
    else
      warn "Could not build ratspace; install rust/cargo, then rerun ./install.sh"
    fi
  else
    warn "Could not download ratspace; cargo is missing for the source fallback"
  fi
  rm -rf "$rs_tmp"
fi

log "Refreshing font cache"
fc-cache -f >/dev/null 2>&1 || true

# nsxiv powers the sxwm photo pickers (Wallpaper/Fastfetch menus). Arch ships
# nsxiv 34 in extra, but a no-sudo machine can't install pacman packages, so
# build the pinned release from source into ~/.local.
NSXIV_VERSION=34
NSXIV_BIN="$HOME/.local/bin/nsxiv"
if ! [ -x "$NSXIV_BIN" ] \
   || [ "$("$NSXIV_BIN" --version 2>/dev/null | head -n 1)" != "nsxiv $NSXIV_VERSION" ]; then
  log "Installing nsxiv $NSXIV_VERSION (photo thumbnail picker)"
  nsxiv_tmp="$(mktemp -d)"
  if curl -fsSL "https://codeberg.org/nsxiv/nsxiv/archive/v${NSXIV_VERSION}.tar.gz" \
     -o "$nsxiv_tmp/nsxiv.tar.gz" >/dev/null 2>&1 \
     && tar -xzf "$nsxiv_tmp/nsxiv.tar.gz" -C "$nsxiv_tmp" >/dev/null 2>&1; then
    nsxiv_src=$(find "$nsxiv_tmp" -maxdepth 1 -type d -name 'nsxiv-*' | head -n 1)
    if [ -n "$nsxiv_src" ] \
       && make -C "$nsxiv_src" PREFIX="$HOME/.local" all install >/dev/null 2>&1; then
      :  # built OK
    else
      warn "Could not build nsxiv $NSXIV_VERSION; photo pickers fall back to feh"
    fi
  else
    warn "Could not download nsxiv $NSXIV_VERSION; photo pickers fall back to feh"
  fi
  rm -rf "$nsxiv_tmp"
fi

log "Installing mermaid-cli for Neovim markdown diagrams (mmdc)"
if command -v npm >/dev/null 2>&1; then
  npm install -g --prefix "$HOME/.local" @mermaid-js/mermaid-cli \
    >/dev/null 2>&1 || warn "Could not install @mermaid-js/mermaid-cli"
  puppeteer_cli="$HOME/.local/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/puppeteer/lib/puppeteer/node/cli.js"
  if [ -f "$puppeteer_cli" ]; then
    node "$puppeteer_cli" browsers install chrome-headless-shell \
      >/dev/null 2>&1 || warn "Could not download chrome-headless-shell for mmdc"
  fi
fi

# --------------------------------------------------------------- dotfiles ---
if (( DO_DOTFILES )); then
  if ! command -v chezmoi >/dev/null 2>&1; then
    warn "chezmoi is not installed."
    warn "Run ./bootstrap-user.sh for a no-sudo install, or run without --no-packages."
    exit 1
  fi

  # Targets this repo manages. Used to clean up old GNU Stow links and to
  # back up pre-existing files on the first chezmoi apply.
  targets=(
    "$HOME/.zshrc" "$HOME/.zprofile"
    "$HOME/.config/nvim" "$HOME/.config/tmux" "$HOME/.config/starship"
    "$HOME/.config/fastfetch" "$HOME/.config/atuin" "$HOME/.config/alacritty"
    "$HOME/.config/ghostty" "$HOME/.config/kitty" "$HOME/.config/superfile"
    "$HOME/.config/mpd" "$HOME/.config/rmpc" "$HOME/.config/zed"
    "$HOME/.config/lazyfile" "$HOME/.config/eza"
    "$HOME/.config/workmux" "$HOME/.config/herdr" "$HOME/.config/wezterm"
    "$HOME/.config/zsh" "$HOME/.config/hachikuji" "$HOME/.config/zathura"
    "$HOME/.config/paru" "$HOME/.config/ratspace"
    "$HOME/.config/dwm" "$HOME/.config/rofi"
    "$HOME/.config/sxwm" "$HOME/.config/sxwmrc"
    "$HOME/.config/nsxiv"
    "$HOME/.Xresources" "$HOME/.xinitrc"
    "$HOME/.config/systemd/user/mpd.service"
    "$HOME/scripts" "$HOME/.local/bin/fastfetch"
    "$HOME/.local/bin/zathura-nvim-edit"
  )

  log "Removing old GNU Stow symlinks owned by this repo"
  for target in "${targets[@]}" "$HOME/.config/systemd" "$HOME/.config/systemd/user"; do
    [ -L "$target" ] || continue
    link="$(readlink "$target")"
    case "$link" in
      /*) resolved="$link" ;;
      *)  resolved="$(realpath -m "$(dirname "$target")/$link")" ;;
    esac
    case "$resolved" in
      "$REPO_DIR"|"$REPO_DIR"/*) rm -f "$target" ;;
    esac
  done

  cfg="$HOME/.config/chezmoi/chezmoi.toml"
  first_apply=1
  if [ -f "$cfg" ] && grep -qF "sourceDir = \"$REPO_DIR\"" "$cfg"; then
    first_apply=0
  fi

  stamp="$(date +%Y%m%d-%H%M%S)"
  if (( first_apply )); then
    log "Backing up conflicting files"
    for target in "${targets[@]}"; do
      if [ -e "$target" ] && [ ! -L "$target" ]; then
        mv "$target" "$target.pre-dotfiles.$stamp"
        printf '    backed up %s\n' "$target"
      fi
    done
  fi

  log "Pointing chezmoi at $REPO_DIR"
  mkdir -p "$HOME/.config/chezmoi"
  if [ -f "$cfg" ] && ! grep -qF "sourceDir = \"$REPO_DIR\"" "$cfg"; then
    mv "$cfg" "$cfg.pre-dotfiles.$stamp"
  fi
  if [ ! -f "$cfg" ]; then
    cat > "$cfg" <<EOF
# Generated by dotfiles-arch/install.sh
# The source tree lives in the checked-out repository. Edit files there, or
# use: chezmoi edit <target>, chezmoi cd, chezmoi diff, chezmoi apply.
sourceDir = "$REPO_DIR"
EOF
  fi

  log "Applying dotfiles with chezmoi"
  chezmoi --source "$REPO_DIR" apply --force
  printf '    %s files applied from %s/home\n' \
    "$(chezmoi --source "$REPO_DIR" managed --include=files | wc -l)" \
    "$REPO_DIR"

  if command -v xdg-mime >/dev/null 2>&1 \
     && { [ -f /usr/share/applications/org.pwmt.zathura-pdf-poppler.desktop ] \
          || [ -f "$HOME/.local/share/applications/org.pwmt.zathura-pdf-poppler.desktop" ]; }; then
    log "Setting Zathura as the default PDF reader"
    xdg-mime default org.pwmt.zathura-pdf-poppler.desktop application/pdf \
      || warn "Could not set Zathura as the default PDF handler"
  fi
fi

# ---------------------------------------------------------- X11 sessions ----
# dwm, st and sxwm are vendored under x11/ (patches already applied). xterm is
# rebuilt from the pinned upstream 414 source with x11/xterm/patches applied.
# Build them into ~/.local so both X11 sessions can find them on PATH. Build
# artifacts are cleaned afterwards so the checkout stays clean.
if [ -d "$REPO_DIR/x11" ]; then
  if ! command -v make >/dev/null 2>&1; then
    warn "make is missing; skipping the X11/DWM/sxwm/xterm build"
  else
    for component in dwm st sxwm; do
      src="$REPO_DIR/x11/$component"
      if [ ! -d "$src" ]; then
        warn "Missing X11 source tree: $src"
        continue
      fi
      log "Building and installing $component (X11)"
      make -C "$src" clean >/dev/null 2>&1 || true
      if make -C "$src"; then
        case "$component" in
          dwm)
            install -Dm755 "$src/dwm" "$HOME/.local/bin/dwm"
            ;;
          st)
            install -Dm755 "$src/st" "$HOME/.local/bin/st"
            install -Dm644 "$src/st.desktop" \
              "$HOME/.local/share/applications/st.desktop"
            ( cd "$src" && tic -sx st.info ) \
              || warn "Could not install the st terminfo entry"
            ;;
          sxwm)
            install -Dm755 "$src/sxwm" "$HOME/.local/bin/sxwm"
            ;;
        esac
      else
        warn "Could not build $component"
        warn "Install the X11 build dependencies, then rerun ./install.sh"
      fi
      make -C "$src" clean >/dev/null 2>&1 || true
    done

    if [ -x "$REPO_DIR/x11/xterm/build.sh" ]; then
      log "Building and installing xterm 414 with the Nerd Font icon patch (X11)"
      if ! "$REPO_DIR/x11/xterm/build.sh" "$HOME/.local/bin/xterm"; then
        warn "Could not build xterm"
        warn "Install the X11 build dependencies, then rerun ./install.sh"
      fi
    fi

    # ly only scans /usr/share/xsessions (the xinitrc entry already starts
    # DWM). Install an sxwm entry next to it so both sessions are selectable.
    if [ -d /usr/share/xsessions ]; then
      log "Installing the sxwm session entry"
      entry=$(mktemp)
      cat >"$entry" <<EOF
[Desktop Entry]
Name=sxwm
Comment=Simple X11 master-stack window manager (no bar; dmenu control center)
Exec=$HOME/.config/sxwm/xinitrc
TryExec=$HOME/.local/bin/sxwm
Type=Application
EOF
      dest=/usr/share/xsessions/sxwm.desktop
      if [ -f "$dest" ] && cmp -s "$entry" "$dest"; then
        printf '    %s (unchanged)\n' "$dest"
        rm -f "$entry"
      elif [ -w /usr/share/xsessions ]; then
        if install -Dm644 "$entry" "$dest"; then
          printf '    %s\n' "$dest"
          rm -f "$entry"
        else
          warn "Could not install $dest"
          warn "Copy it manually: sudo install -Dm644 $entry $dest"
        fi
      elif sudo -n install -Dm644 "$entry" "$dest" 2>/dev/null \
           || sudo install -Dm644 "$entry" "$dest"; then
        printf '    %s\n' "$dest"
        rm -f "$entry"
      else
        warn "Could not install $dest"
        warn "Copy it manually: sudo install -Dm644 $entry $dest"
      fi
    fi
  fi
fi

# --------------------------------------------------------------- tmux -------
if [ -x "$HOME/.local/share/tmux/plugins/tpm/bin/install_plugins" ]; then
  log "Installing tmux plugins with tpm"
  "$HOME/.local/share/tmux/plugins/tpm/bin/install_plugins" >/dev/null 2>&1 \
    || warn "tmux plugin install reported an error (prefix + I retries inside tmux)"
fi

# ---------------------------------------------------------------- tldr -------
if command -v tldr >/dev/null 2>&1; then
  log "Refreshing the tldr page cache"
  tldr --update >/dev/null 2>&1 || warn "Could not update the tldr cache"
fi

# ------------------------------------------------------------- neovim ------
if command -v nvim >/dev/null 2>&1; then
  log "Bootstrapping Neovim plugins (vim.pack)"
  nvim --headless +qa || warn "vim.pack plugin install reported an error"

  log "Installing Mason tools and LSP servers"
  nvim --headless "+MasonToolsInstallSync" +qa || warn "Mason install reported an error"

  log "Building Neovim native helpers"
  nvim --headless "+lua require('sethy.plugins.native-build').ensure()" +qa \
    || warn "Native helper build reported an error"
fi

# ------------------------------------------------------------------- mpd ----
if command -v systemctl >/dev/null 2>&1 && command -v mpd >/dev/null 2>&1; then
  log "Enabling MPD user service"
  systemctl --user daemon-reload 2>/dev/null || true
  systemctl --user enable --now mpd.service 2>/dev/null \
    || warn "Could not start mpd.service (start it later with: systemctl --user enable --now mpd)"
fi

log "Done"
cat <<'EOF'

Next steps:
  * Open a new terminal (or run: exec zsh)
  * Neovim plugins/LSPs, tmux plugins, fonts, MPD, and tldr are already set up
  * In Neovim, try :LspGuide, s (Flash jump), and visual <leader>sr (SnipRun)
  * Check configs with: nvim, tmux, ghostty, kitty, fastfetch, atuin

Dotfiles are managed by chezmoi from home/ in this repository:
  chezmoi diff          # preview changes
  chezmoi edit ~/.zshrc # edit the source file
  chezmoi apply         # write the source state to $HOME
  chezmoi cd            # shell in the source directory

Choose xinitrc in the ly session list to start DWM: Polybar, Rofi, Dunst,
Picom and Nautilus make up the desktop, and st/xterm use kitty's palette
and zoom keys with a larger 16pt face. Super+Shift+Return opens st and
Super+Ctrl+Return opens xterm.

Choose sxwm in the ly session list for the no-bar X11 session: same keymap
as DWM, but no Polybar. Every bar widget is a dmenu menu; press
Super+Shift+Space for the control center, or Super+Shift+O/V/W/N for
windows, volume, Wi-Fi and notifications. See ~/.config/sxwm/README.md for
the keymap and the DWM features sxwm cannot reproduce.

Desktop configs live in:
  ~/.config/dwm/         X11 session, Polybar and helper scripts
  ~/.config/sxwm/        no-bar X11 session and dmenu menus

DWM, st and sxwm are built from the vendored sources in x11/ (see
~/.config/dwm/README.md and ~/.config/sxwm/README.md for bindings and the
build commands). xterm is rebuilt from the pinned upstream 414 source with
the Nerd Font icon patch in x11/xterm/.

This repository targets Arch Linux only; there are no macOS configs in it.
EOF
