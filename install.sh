#!/usr/bin/env bash
# Install the Arch Linux port of these dotfiles.
#
#   ./install.sh                # packages (paru + AUR), dotfiles and Impasto
#   ./install.sh --no-packages  # only apply dotfiles
#   ./install.sh --no-dotfiles  # only install packages
#   ./install.sh --no-aur       # skip paru and the AUR packages
#   ./install.sh --no-impasto   # skip the Impasto Hyprland shell clone
#
# Run as your normal user, not root: this script calls sudo itself.

set -euo pipefail

# Prefer user-space fallbacks installed by bootstrap-user.sh.
export PATH="$HOME/.local/bin:$PATH"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DO_PACKAGES=1
DO_DOTFILES=1
DO_AUR=1
DO_IMPASTO=1

for arg in "$@"; do
  case "$arg" in
    --no-packages) DO_PACKAGES=0 ;;
    --no-dotfiles) DO_DOTFILES=0 ;;
    --no-aur)      DO_AUR=0 ;;
    --no-impasto)  DO_IMPASTO=0 ;;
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
  # language runtimes and build tools for LSPs, Treesitter and AUR builds
  base-devel go rust nodejs npm python python-pip deno
  # fonts and icons (Ghostty, Kitty, terminals, Neovim)
  ttf-jetbrains-mono-nerd ttf-nerd-fonts-symbols ttf-nerd-fonts-symbols-mono
  noto-fonts noto-fonts-emoji
  # desktop session: Umbriel compositor, Noctalia shell, Luciole file manager
  # (the compositor and file manager themselves are AUR packages below)
  noctalia ly polkit xdg-desktop-portal xdg-desktop-portal-gtk
  ddcutil brightnessctl
  # X11/DWM/sxwm sessions (dwm, st, sxwm and patched xterm are built by this script)
  xorg-server xorg-xinit xorg-xrdb xorg-xprop xorg-xset xorg-xsetroot
  xorg-setxkbmap xorg-xrandr xorg-server-xephyr xorg-xinput
  libx11 libxi libxinerama libxcursor libxfixes libxft freetype2 fontconfig harfbuzz pkgconf
  xterm dmenu polybar picom rofi dunst feh nautilus i3lock
  xdotool wmctrl playerctl pavucontrol htop
  # Wayland/Hyprland session with the Impasto shell (dynamic island)
  hyprland quickshell awww hypridle hyprlock hyprsunset
  xdg-desktop-portal-hyprland polkit-kde-agent qt6ct hyprpicker hyprshutdown
  grim slurp gtk3 libnotify xdg-user-dirs qt6-multimedia qt6-multimedia-ffmpeg
  papirus-icon-theme breeze-icons inter-font adwaita-fonts
  unicode-emoji unicode-cldr-annotations iso-codes noto-fonts-cjk
)

# AUR packages used by the configs (plus paru itself, bootstrapped below).
AUR_PKGS=(
  sesh-bin workmux-bin herdr-bin zsh-vi-mode
  bun-bin wtp-bin carapace-bin
  lazyfile-git
  umbriel-git luciole-git xdg-desktop-portal-umbriel-git
  bibata-cursor-theme-bin whitesur-icon-theme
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

# Link one file or directory of the Impasto checkout into place. Anything
# already there that is not our symlink is moved aside, never deleted.
link_impasto() {
  local src="$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mv "$dst" "$dst.pre-impasto.$IMPASTO_STAMP"
    printf '    backed up %s\n' "$dst"
  fi
  ln -s "$src" "$dst"
}

# Impasto is a full Quickshell shell (bar, dynamic island, panels). It lives
# outside the dotfiles repo because its wallpaper collection is large; link
# the shell, wallpapers and CLI into place here. The Hyprland modules in this
# repo start it with `qs -d`.
install_impasto() {
  local dir="${XDG_DATA_HOME:-$HOME/.local/share}/impasto-src"
  local shell="$dir/home/.config/quickshell"
  local wallpapers="$dir/home/.local/share/wallpapers"
  local state="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell"
  local settings="$state/settings.json"
  IMPASTO_STAMP="$(date +%Y%m%d-%H%M%S)"

  if ! command -v git >/dev/null 2>&1; then
    warn "git is missing; skipping the Impasto shell clone"
    return 0
  fi

  if [ -d "$dir/.git" ]; then
    log "Updating Impasto shell"
    git -C "$dir" pull --ff-only --quiet \
      || warn "Could not fast-forward Impasto; keeping the current checkout"
  else
    log "Cloning Impasto shell to $dir"
    mkdir -p "$(dirname "$dir")"
    if ! git clone --depth=1 https://github.com/andreumassanet/impasto.git "$dir"; then
      warn "Could not clone Impasto; the Hyprland shell will be missing"
      return 0
    fi
  fi

  mkdir -p "$HOME/.config" "$HOME/.local/share" "$HOME/.local/bin"

  link_impasto "$shell" "$HOME/.config/quickshell"

  if [ -L "$HOME/.local/share/wallpapers" ]; then
    if [ "$(readlink "$HOME/.local/share/wallpapers")" != "$wallpapers" ]; then
      warn "Keeping existing ~/.local/share/wallpapers symlink"
    fi
  elif [ -d "$HOME/.local/share/wallpapers" ] \
       && [ -n "$(ls -A "$HOME/.local/share/wallpapers" 2>/dev/null)" ]; then
    warn "Keeping existing ~/.local/share/wallpapers (not linking Impasto's collection)"
  else
    link_impasto "$wallpapers" "$HOME/.local/share/wallpapers"
  fi

  # The small data folder (palette board, camera samples, example profiles):
  # add whatever is missing without overwriting choices made in the shell.
  mkdir -p "$HOME/.local/share/impasto"
  cp -an "$dir/home/.local/share/impasto/." "$HOME/.local/share/impasto/" \
    2>/dev/null || true

  link_impasto "$dir/home/.local/bin/impasto" "$HOME/.local/bin/impasto"

  # The rest of Impasto's shell-only file set: the greeting font, the file
  # manager icon and the zsh completion for the `impasto` command.
  local rel
  for rel in \
    "home/.local/share/fonts/GrapeNuts-Regular.ttf" \
    "home/.local/share/fonts/GrapeNuts-OFL.txt" \
    "home/.local/share/icons/hicolor/scalable/apps/impasto-files.svg" \
    "home/.local/share/zsh/site-functions/_impasto"
  do
    link_impasto "$dir/$rel" "$HOME/.local/share/${rel#home/.local/share/}"
  done

  # Impasto paints kitty, GTK/Qt, Neovim and other apps from the wallpaper
  # when `themeTargets` is null/absent. This repo keeps its own themes, so
  # start with none selected, exactly as Impasto's `--shell-only` install
  # does. A list already chosen in Settings is left alone.
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$settings" <<'PYTHON' || warn "Could not write $settings; Impasto may repaint other apps until you choose targets in Settings"
import json
import os
import sys

path = sys.argv[1]
try:
    with open(path, encoding="utf-8") as handle:
        settings = json.load(handle)
except FileNotFoundError:
    settings = {}
if "themeTargets" not in settings:
    settings["themeTargets"] = []
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + ".tmp", "w", encoding="utf-8") as handle:
        json.dump(settings, handle, indent=2)
    os.replace(path + ".tmp", path)
PYTHON
  else
    warn "python3 is missing; could not set themeTargets=[] in $settings"
  fi

  # Seed the greeting scenes once if ImageMagick is there, like `setup` does.
  if [ ! -e "$state/greeting.gif" ] || [ ! -f "$state/greeting" ]; then
    if command -v python3 >/dev/null 2>&1 \
       && { command -v magick >/dev/null 2>&1 || command -v convert >/dev/null 2>&1; }; then
      python3 "$shell/scripts/greeting.py" seed >/dev/null 2>&1 \
        || warn "Could not seed Impasto's greeting scenes"
    fi
  fi

  if ! command -v qs >/dev/null 2>&1 && ! command -v quickshell >/dev/null 2>&1; then
    warn "quickshell is not installed; install it to run the Impasto shell"
  fi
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

if (( DO_IMPASTO )); then
  install_impasto
fi

# -------------------------------------------------------------- user setup ---
log "Creating runtime directories"
mkdir -p \
  "$HOME/.local/bin" \
  "$HOME/.local/share/mpd/playlists" \
  "$HOME/.local/share/tmux/plugins" \
  "$HOME/.config" "$HOME/.config/systemd/user" \
  "$HOME/.config/umbriel" \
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

log "Refreshing font cache"
fc-cache -f >/dev/null 2>&1 || true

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
    "$HOME/.config/workmux" "$HOME/.config/herdr" "$HOME/.config/wezterm"
    "$HOME/.config/zsh"
    "$HOME/.config/noctalia" "$HOME/.config/umbriel" "$HOME/.config/luciole"
    "$HOME/.config/dwm" "$HOME/.config/rofi"
    "$HOME/.config/hypr"
    "$HOME/.config/sxwm" "$HOME/.config/sxwmrc"
    "$HOME/.Xresources" "$HOME/.xinitrc"
    "$HOME/.config/systemd/user/mpd.service"
    "$HOME/scripts" "$HOME/.local/bin/fastfetch"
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

  # This repo's Hyprland config replaces the old single-file generated one.
  # Back that up even when chezmoi was already pointed here before this change.
  if [ -e "$HOME/.config/hypr" ] && [ ! -d "$HOME/.config/hypr/modules" ]; then
    mv "$HOME/.config/hypr" "$HOME/.config/hypr.pre-dotfiles.$stamp"
    printf '    backed up %s\n' "$HOME/.config/hypr"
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

This is a complete Wayland desktop: Umbriel is the compositor, Noctalia is
the shell (bar, panels, notifications), and Luciole is the file manager.
Log in through ly and choose the Umbriel session.

An optional X11 session is installed too. Choose xinitrc in the ly session
list to start DWM, the X11 counterpart of the same desktop: Polybar, Rofi,
Dunst, Picom and Nautilus replace the Wayland-only shell, and st/xterm use
kitty's palette and zoom keys with a larger 16pt face. Super+Shift+Return
opens st and Super+Ctrl+Return opens xterm.

Choose sxwm in the ly session list for the no-bar X11 session: same keymap
as DWM, but no Polybar. Every bar widget is a dmenu menu; press
Super+Shift+Space for the control center, or Super+Shift+O/V/W/N for
windows, volume, Wi-Fi and notifications. See ~/.config/sxwm/README.md for
the keymap and the DWM features sxwm cannot reproduce.

Desktop configs live in:
  ~/.config/umbriel/     compositor (config.toml includes modules/*.toml)
  ~/.config/noctalia/    shell and bar
  ~/.config/luciole/     file manager base settings
  ~/.config/dwm/         X11 session, Polybar and helper scripts
  ~/.config/sxwm/        no-bar X11 session and dmenu menus

DWM, st and sxwm are built from the vendored sources in x11/ (see
~/.config/dwm/README.md and ~/.config/sxwm/README.md for bindings and the
build commands). xterm is rebuilt from the pinned upstream 414 source with
the Nerd Font icon patch in x11/xterm/.

This repository targets Arch Linux only; there are no macOS configs in it.
EOF
