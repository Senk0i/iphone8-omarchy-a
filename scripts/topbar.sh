#!/usr/bin/env bash
# Hide or show the top bar's contents (time, indicators, audio, Bluetooth,
# Wi-Fi, battery, the Omarchy menu). Hidden, the bar is empty and clear but
# still there, so pulling down from the top still opens the control center and
# the notification center. The Omarchy menu is then the "Omarchy" tile in the
# control center (halftone-home/NetOverlay.qml, horizontal home screen only).
#
#   scripts/topbar.sh hide
#   scripts/topbar.sh show      the bar as it was before hide (the rollback)
#   scripts/topbar.sh status
#
# Options: --home DIR   act on DIR/.config/... instead of $HOME (for tests)
#
# Edits only the bar: part of ~/.config/omarchy-ipad/shell.json (a copy is
# kept first); the shell applies it live, so nothing is restarted.
set -euo pipefail

action="" home=$HOME
while (( $# )); do
  case $1 in
    hide|show|status) action=$1 ;;
    --home) home=$2; shift ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
[[ -n $action ]] || { sed -n '2,15p' "$0"; exit 2; }

config="$home/.config/omarchy-ipad/shell.json"
state_dir="$home/.local/state/iphone8-bootstrap/topbar"
saved="$state_dir/bar.json"
[[ -f $config ]] || { echo "no $config" >&2; exit 1; }

hidden() {
  jq -e '(.bar.layout // {}) as $l
    | ([$l[]? | length] | add // 0) == 0 and .bar.background == "none"' "$config" >/dev/null
}
if [[ $action == status ]]; then
  hidden && echo "top bar: hidden" || echo "top bar: shown"
  exit 0
fi

mkdir -p "$state_dir"
cp -a "$config" "$state_dir/shell.json.$(date +%Y%m%d-%H%M%S).$action"

if [[ $action == hide ]]; then
  hidden && { echo "top bar: already hidden"; exit 0; }
  jq '.bar' "$config" >"$saved"
  filter='.bar.background = "none"
    | .bar.layout = {left: [], centerBegin: [], center: [], centerEnd: [], right: []}'
  args=()
else
  if [[ -s $saved ]]; then
    bar=$saved
  else
    bar=$(mktemp); jq '.bar' "${OMARCHY_PATH:-/usr/share/omarchy}/config/omarchy-ipad/shell.json" >"$bar"
  fi
  filter='.bar = $bar[0]'
  args=(--slurpfile bar "$bar")
fi
tmp=$(mktemp "$config.XXXXXX")
jq "${args[@]}" "$filter" "$config" >"$tmp"
jq -e . "$tmp" >/dev/null   # never write a broken shell.json
chmod --reference="$config" "$tmp"
mv "$tmp" "$config"
hidden && echo "top bar: hidden" || echo "top bar: shown"
