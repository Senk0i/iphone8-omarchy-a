#!/usr/bin/env bash
# Restore this iPhone 8 (D201) Omarchy A setup from the repo.
# Idempotent: re-running changes only what differs. Anything it replaces is
# copied first to ~/.local/state/iphone8-bootstrap/backup-<time>/.
#
#   ./bootstrap.sh              everything (asks for sudo once for packages)
#   ./bootstrap.sh --user-only  skip the sudo steps (packages, sftp link)
#   ./bootstrap.sh --dry-run    print what would change, change nothing
set -euo pipefail
REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$REPO/scripts/files.sh"

USER_ONLY=0 DRY=0
for arg in "$@"; do
  case $arg in
    --user-only) USER_ONLY=1 ;;
    --dry-run) DRY=1 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

BACKUP="$HOME/.local/state/iphone8-bootstrap/backup-$(date +%Y%m%d-%H%M%S)"
say()  { printf '\n\033[1;33m==> %s\033[0m\n' "$*"; }
note() { printf '    %s\n' "$*"; }
run()  { if (( DRY )); then note "would run: $*"; else "$@"; fi; }
backup() { # <absolute path under $HOME>
  local rel=${1#$HOME/}
  (( DRY )) && { note "would back up ~/$rel"; return; }
  mkdir -p "$BACKUP/$(dirname "$rel")"
  cp -aL "$1" "$BACKUP/$rel"
  note "backed up ~/$rel"
}

# --- 1. Packages --------------------------------------------------------------
if (( ! USER_ONLY )); then
  say "Packages"
  # Sync the package databases only if one is missing (a fresh install). A
  # full upgrade is left to you: on this phone the kernel comes from pacman.
  missing_db=0
  for repo in $(pacman-conf --repo-list); do
    [[ -f /var/lib/pacman/sync/$repo.db ]] || missing_db=1
  done
  (( missing_db )) && run sudo pacman -Sy
  mapfile -t pkgs < <(grep -hvE '^\s*(#|$)' "$REPO/packages/pacman.txt")
  pkgs+=(git stow openssh github-cli curl)
  need=()
  for p in "${pkgs[@]}"; do pacman -Qq "$p" &>/dev/null || need+=("$p"); done
  if (( ${#need[@]} )); then run sudo pacman -S --needed --noconfirm "${need[@]}"
  else note "all $(printf '%s\n' "${pkgs[@]}" | sort -u | wc -l) packages present"; fi

  mapfile -t foreign < <(grep -hvE '^\s*(#|$)' "$REPO/packages/foreign.txt" 2>/dev/null || true)
  if (( ${#foreign[@]} )); then
    fneed=()
    for p in "${foreign[@]}"; do pacman -Qq "$p" &>/dev/null || fneed+=("$p"); done
    (( ${#fneed[@]} )) && run yay -S --needed --noconfirm "${fneed[@]}"
  fi

  # --- 2. scp/SFTP: dropbear looks for /usr/libexec/sftp-server -------------
  say "SFTP for dropbear"
  if [[ $(readlink -f /usr/libexec/sftp-server 2>/dev/null) == /usr/lib/ssh/sftp-server ]]; then
    note "already linked"
  else
    run sudo ln -sf /usr/lib/ssh/sftp-server /usr/libexec/sftp-server
  fi
fi

command -v stow >/dev/null || { echo "stow is not installed; run without --user-only first." >&2; exit 1; }

# --- 3. Dotfiles (stow) -------------------------------------------------------
say "Dotfiles"
# Clear the way for stow: a plain file where a link belongs is backed up
# (or simply removed when identical to the repo copy).
prepare() { # <stow package> <path under $HOME>
  local target="$HOME/$2" src="$REPO/dotfiles/$1/$2"
  [[ -e $src ]] || return 0
  if [[ -L $target ]]; then
    [[ $(readlink -f "$target") == "$(readlink -f "$src")" ]] && return 0
    backup "$target"; run rm -f "$target"
  elif [[ -e $target ]]; then
    if cmp -s "$target" "$src"; then
      (( DRY )) && note "~/$2: identical to the repo, would replace with a link"
    else
      backup "$target"
    fi
    (( DRY )) || rm -f "$target"
  fi
  (( DRY )) && note "would link ~/$2 -> dotfiles/$1/$2"
  return 0
}
packages=()
for entry in "${STOWED[@]}"; do
  read -r pkg path <<<"$entry"; prepare "$pkg" "$path"; packages+=("$pkg")
done
mapfile -t packages < <(printf '%s\n' "${packages[@]}" | sort -u)
# --no-folding links files, never whole directories, so apps that write new
# files next to ours (theme hooks, plugin caches) write into $HOME, not the repo.
# A dry run can't hand this to `stow --simulate`: the files above weren't
# really cleared, so stow would report them as conflicts and abort.
if (( DRY )); then
  note "would stow: ${packages[*]}"
else
  stow --dir="$REPO/dotfiles" --target="$HOME" --no-folding --restow "${packages[@]}"
  note "stowed: ${packages[*]}"
fi

# --- 4. Managed files (copied: Omarchy rewrites them in place) ----------------
say "Managed configs"
for path in "${MANAGED[@]}"; do
  src="$REPO/managed/$path" target="$HOME/$path"
  [[ -f $src ]] || continue
  if cmp -s "$src" "$target" 2>/dev/null; then continue; fi
  [[ -e $target ]] && backup "$target"
  run mkdir -p "$(dirname "$target")"
  run cp "$src" "$target"
  note "restored ~/$path"
done

# Whole folders (the rice's plugin and theme): copied as real files, since
# Omarchy refuses symlinks in a plugin folder. A folder that differs is
# backed up, then replaced, so files deleted from the repo go away too.
plugins_changed=0
for dir in "${MANAGED_DIRS[@]}"; do
  src="$REPO/managed/$dir" target="$HOME/$dir"
  [[ -d $src ]] || continue
  if [[ -d $target && ! -L $target ]] && diff -rq "$src" "$target" >/dev/null 2>&1; then continue; fi
  [[ -e $target ]] && backup "$target"
  run rm -rf "$target"
  run mkdir -p "$(dirname "$target")"
  run cp -r "$src" "$target"
  note "restored ~/$dir/"
  [[ $dir == .config/omarchy/plugins/* ]] && plugins_changed=1
done
# Tell a running shell to pick up plugin changes (as omarchy-plugin-add does).
if (( plugins_changed && ! DRY )) && command -v omarchy-shell >/dev/null; then
  export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)} OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
  omarchy-shell shell rescanPlugins >/dev/null 2>&1 && note "shell rescanned plugins" || true
fi

# Weather location: a local file, never committed. config/weather.json (yours,
# gitignored) wins; without it a fresh install gets the example to edit.
say "Weather location"
wsrc="$REPO/config/weather.json" wdst="$HOME/.config/halftone/weather.json"
if [[ -f $wsrc ]]; then
  if ! cmp -s "$wsrc" "$wdst" 2>/dev/null; then
    [[ -e $wdst ]] && backup "$wdst"
    run mkdir -p "$(dirname "$wdst")"; run cp "$wsrc" "$wdst"; note "restored ~/.config/halftone/weather.json"
  else note "weather location unchanged"; fi
elif [[ -f $wdst ]]; then
  note "using ~/.config/halftone/weather.json"
else
  run mkdir -p "$(dirname "$wdst")"; run cp "$REPO/config/weather.example.json" "$wdst"
  note "no location set: edit ~/.config/halftone/weather.json (place, latitude, longitude)"
fi

# --- 5. PATH: ~/.local/bin for the shell AND the desktop ----------------------
say "PATH"
# Shell: .bashrc (stowed above) exports it. Desktop: the login session sets
# PATH=/usr/local/bin:/usr/bin before starting labwc, and labwc applies
# ~/.config/labwc/environment to everything it starts (autostart, the shell,
# the dock, the "add Claude account" flow). Written with an absolute path
# because the session's PATH is fixed. systemd user services get it from
# ~/.config/environment.d/10-local-bin.conf (stowed above).
envfile="$HOME/.config/labwc/environment"
want="PATH=$HOME/.local/bin:/usr/local/bin:/usr/bin"
if grep -qxF "$want" "$envfile" 2>/dev/null; then
  note "labwc environment already has ~/.local/bin"
elif (( DRY )); then
  note "would set $want in ~/.config/labwc/environment"
else
  [[ -f $envfile ]] && backup "$envfile"
  mkdir -p "$(dirname "$envfile")"
  { grep -v '^PATH=' "$envfile" 2>/dev/null || true; echo "$want"; } >"$envfile.tmp"
  mv "$envfile.tmp" "$envfile"
  note "set $want (takes effect at next login)"
fi

# --- 6. Theme -----------------------------------------------------------------
say "Theme"
if [[ -f $REPO/managed/theme.name ]]; then
  theme=$(<"$REPO/managed/theme.name")
  current=$(cat "$HOME/$THEME_STATE" 2>/dev/null || true)
  if [[ $theme == "$current" ]]; then note "theme already $theme"
  elif [[ -n ${WAYLAND_DISPLAY:-} ]] || [[ -S ${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/wayland-0 ]]; then
    export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)} WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-0}
    export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
    run "$OMARCHY_PATH/bin/omarchy-theme-set" "$theme"
  else
    note "no desktop running: after login, run omarchy-theme-set $theme"
  fi
fi

# --- 7. Claude Code (native installer) ----------------------------------------
say "Claude Code"
if [[ -x $HOME/.local/bin/claude ]]; then
  note "installed: $("$HOME/.local/bin/claude" --version 2>/dev/null || echo present)"
elif (( DRY )); then
  note "would run the native installer (curl -fsSL https://claude.ai/install.sh | bash)"
else
  curl -fsSL https://claude.ai/install.sh | bash
fi

# --- 8. Repo hygiene ----------------------------------------------------------
if [[ -d $REPO/.git ]]; then
  hook="$REPO/.git/hooks/pre-commit"
  [[ -L $hook ]] || run ln -sf ../../scripts/secret-scan.sh "$hook"
fi

say "Done"
[[ -d $BACKUP ]] && note "replaced files were backed up to ${BACKUP/#$HOME/\~}"
note "Log out and back in (or reboot) so the desktop picks up the new PATH."
note "GitHub: gh auth login is not restored on purpose (token). Run it yourself."
note "Horizontal home screen (installed, off by default): after logging back in,"
note "  scripts/homescreen.sh on    (restarts the shell; unlock once)"
note "  scripts/homescreen.sh off   (back to the vertical card; works over SSH)"
