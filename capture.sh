#!/usr/bin/env bash
# Copy the phone's live configuration into this repo, ready to commit.
# Run it before every commit. It never touches $HOME, only the repo.
set -euo pipefail
REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$REPO/scripts/files.sh"
cd "$REPO"

copy_in() { # <live path> <repo path>
  local src=$1 dst=$2
  [[ -e $src ]] || { echo "  skip (missing): ${src#$HOME/}"; return; }
  mkdir -p "$(dirname "$dst")"
  # A stowed file is a symlink into the repo already: nothing to copy.
  if [[ -L $src && $(readlink -f "$src") == "$(readlink -f "$dst" 2>/dev/null)" ]]; then return; fi
  cmp -s "$src" "$dst" 2>/dev/null || { cp -L "$src" "$dst"; echo "  updated: ${dst#$REPO/}"; }
}

echo "Stowed dotfiles:"
for entry in "${STOWED[@]}"; do
  read -r pkg path <<<"$entry"
  live="$HOME/$path"
  # Something replaced the stow symlink with a plain file: keep its content.
  [[ -f $live && ! -L $live ]] && [[ -e "dotfiles/$pkg/$path" ]] &&
    echo "  note: ${path} is no longer a symlink; bootstrap.sh will relink it."
  copy_in "$live" "dotfiles/$pkg/$path"
done

echo "Managed files:"
for path in "${MANAGED[@]}"; do copy_in "$HOME/$path" "managed/$path"; done
# Whole folders: mirror live -> repo, including deletions.
for dir in "${MANAGED_DIRS[@]}"; do
  [[ -d $HOME/$dir ]] || { echo "  skip (missing): $dir/"; continue; }
  if ! diff -rq "$HOME/$dir" "managed/$dir" >/dev/null 2>&1; then
    rm -rf "managed/$dir"; mkdir -p "$(dirname "managed/$dir")"
    cp -r "$HOME/$dir" "managed/$dir"
    echo "  updated: managed/$dir/"
  fi
done
if [[ -f $HOME/$THEME_STATE ]]; then
  cmp -s "$HOME/$THEME_STATE" managed/theme.name || { cp "$HOME/$THEME_STATE" managed/theme.name; echo "  updated: managed/theme.name"; }
fi

echo "Packages:"
pacman -Qqen 2>/dev/null >packages/pacman.txt
pacman -Qqem 2>/dev/null >packages/foreign.txt || true
echo "  $(wc -l <packages/pacman.txt) native, $(wc -l <packages/foreign.txt) foreign"

echo "Test report:"
if [[ -d $HOME/orchard-test-report ]]; then
  for f in "$HOME"/orchard-test-report/*; do copy_in "$f" "test-report/$(basename "$f")"; done
fi

echo
git status --short
