#!/usr/bin/env bash
# The top bar for the horizontal home screen, as in the reference: on the City
# page (the first) the bar is empty, so the sky runs up to the top; on the
# other pages its widgets come back, on a clear background.
#
#   bar.sh city      empty bar, clear
#   bar.sh other     the saved widgets, clear
#   bar.sh restore   the bar exactly as saved (homescreen.sh off runs this)
#
# The saved bar is ~/.local/state/iphone8-bootstrap/topbar/bar.json (kept by
# scripts/topbar.sh hide, or here the first time a full bar is seen); without
# it, Omarchy's default bar. Only the bar: part of shell.json is written, and
# only when it changes; the shell applies it live.
set -euo pipefail
mode=${1:-}
config="$HOME/.config/omarchy-ipad/shell.json"
saved="$HOME/.local/state/iphone8-bootstrap/topbar/bar.json"
[[ -f $config ]] || exit 0
mkdir -p "$(dirname "$saved")"

# remember a full bar before ever emptying it
if [[ ! -s $saved ]] && jq -e '([.bar.layout[]? | length] | add // 0) > 0' "$config" >/dev/null; then
  jq '.bar' "$config" >"$saved"
fi
if [[ -s $saved ]]; then bar=$saved
else bar=$(mktemp); jq '.bar' "${OMARCHY_PATH:-/usr/share/omarchy}/config/omarchy-ipad/shell.json" >"$bar"; fi

case $mode in
  city)    filter='.bar = ($bar[0] + {background: "none", layout: {left: [], centerBegin: [], center: [], centerEnd: [], right: []}})' ;;
  other)   filter='.bar = ($bar[0] + {background: "none"})' ;;
  restore) filter='.bar = $bar[0]' ;;
  *) echo "usage: bar.sh city|other|restore" >&2; exit 2 ;;
esac
tmp=$(mktemp "$config.XXXXXX")
jq --slurpfile bar "$bar" "$filter" "$config" >"$tmp"
if jq -e . "$tmp" >/dev/null && ! cmp -s <(jq -S .bar "$tmp") <(jq -S .bar "$config"); then
  chmod --reference="$config" "$tmp"; mv "$tmp" "$config"
else
  rm -f "$tmp"
fi
