#!/usr/bin/env bash
# Switch the home screen between Omarchy's own (with the halftone card on
# Today, paged vertically) and the halftone home screen (the pages side by
# side, then every app): plugins/halftone-homescreen, a clone of omarchy.home.
#
#   scripts/homescreen.sh on       halftone home screen
#   scripts/homescreen.sh off      Omarchy's home screen (the rollback)
#   scripts/homescreen.sh status
#
# Options: --home DIR   act on DIR/.config/... instead of $HOME (for tests)
#          --no-restart edit shell.json only; don't restart the shell
#
# Safe over SSH and with the shell dead: it edits shell.json directly (a copy
# is kept first), then restarts only the shell (omarchy-restart-shell), never
# labwc. Nothing outside ~/.config and ~/.local/state is touched.
set -euo pipefail
REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

action="" home=$HOME restart=1
while (( $# )); do
  case $1 in
    on|off|status) action=$1 ;;
    --home) home=$2; shift ;;
    --no-restart) restart=0 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
[[ -n $action ]] || { sed -n '2,15p' "$0"; exit 2; }

CLONE=halftone.homescreen SOURCE=omarchy.home
config="$home/.config/omarchy-ipad/shell.json"
plugin="$home/.config/omarchy/plugins/halftone-homescreen"
[[ -f $config ]] || { echo "no $config" >&2; exit 1; }

state() {
  jq -r --arg c "$CLONE" --arg s "$SOURCE" '
    if ((.plugins // []) | any(.id == $c)) and ((.disabledPlugins // []) | index($s))
    then "on" else "off" end' "$config"
}

if [[ $action == status ]]; then
  echo "home screen: $(state) ($( [[ $(state) == on ]] && echo halftone || echo omarchy ))"
  exit 0
fi

if [[ $action == on && ! -f $plugin/manifest.json ]]; then
  echo "installing the clone from the repo into $plugin"
  mkdir -p "$(dirname "$plugin")"
  cp -r "$REPO/managed/.config/omarchy/plugins/halftone-homescreen" "$plugin"
fi

backup_dir="$home/.local/state/iphone8-bootstrap/homescreen"
mkdir -p "$backup_dir"
cp -a "$config" "$backup_dir/shell.json.$(date +%Y%m%d-%H%M%S).$action"

if [[ $action == on ]]; then
  filter='.plugins = (((.plugins // []) | map(select(.id != $c))) + [{id: $c}])
          | .disabledPlugins = (((.disabledPlugins // []) | map(select(. != $s))) + [$s])'
else
  filter='.plugins = ((.plugins // []) | map(select(.id != $c)))
          | .disabledPlugins = ((.disabledPlugins // []) | map(select(. != $s)))
          | if (.disabledPlugins | length) == 0 then del(.disabledPlugins) else . end'
fi
tmp=$(mktemp "$config.XXXXXX")
jq --arg c "$CLONE" --arg s "$SOURCE" "$filter" "$config" >"$tmp"
jq -e . "$tmp" >/dev/null   # never write a broken shell.json
chmod --reference="$config" "$tmp"
mv "$tmp" "$config"
echo "home screen: $(state) (shell.json backed up to $backup_dir)"
# Off: the clone no longer drives the top bar (empty on its City page), so
# put the bar back as it was saved.
if [[ $action == off && -x $plugin/bar.sh ]]; then
  HOME=$home "$plugin/bar.sh" restore && echo "top bar: restored"
fi

# Only the real home's shell is ever restarted: omarchy-restart-shell acts on
# the session's shell, so a test config (--home elsewhere) must not trigger it.
if (( restart )) && [[ $(realpath "$home") != $(realpath "$HOME") ]]; then
  echo "--home is not \$HOME: not restarting any shell"; restart=0
fi
if (( restart )); then
  export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy} XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
  "$OMARCHY_PATH/bin/omarchy-restart-shell" && echo "shell restarted" ||
    echo "shell restart failed; shell.json is already switched, so the next start uses it" >&2
fi
