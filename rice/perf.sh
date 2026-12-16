#!/usr/bin/env bash
# Sample the shell's CPU use, the battery current and whether the halftone
# card is on screen, every INTERVAL seconds for DURATION seconds.
#   rice/perf.sh [duration=300] [interval=10]
#
# It trusts only log lines tagged with the build id of the card that is
# installed (Pager.qml's `build`), and refuses to run unless the running shell
# logged that build loading: a shell can keep an older card in memory after
# the files change (restart it with omarchy-restart-shell).
# Battery drain is averaged over Discharging samples only.
set -euo pipefail
DUR=${1:-300} STEP=${2:-10}
HZ=$(getconf CLK_TCK)
LOG=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/omarchy-shell.log
BAT=/sys/class/power_supply/macsmc-battery
PAGER=$HOME/.config/omarchy/plugins/halftone-home/Pager.qml

build=$(sed -nE 's/.*property string build: "([^"]+)".*/\1/p' "$PAGER")
[[ -n $build ]] || { echo "no build id in $PAGER" >&2; exit 1; }
tag="halftone[$build]:"
pid=$(pgrep -x quickshell | head -1)
[[ -n $pid ]] || { echo "quickshell is not running" >&2; exit 1; }
started=$(ps -o lstart= -p "$pid")

# Only what the running shell wrote: the log from its last "Launching config"
# line on (the launcher appends every shell instance to the same file).
clean() {
  sed 's/\x1b\[[0-9;]*m//g' "$LOG" |
    awk '/INFO: Launching config:/ { n = 0; delete buf } { buf[n++] = $0 } END { for (i = 0; i < n; i++) print buf[i] }'
}
# grep -c, not grep -q: -q quits early and pipefail would report the match
# as a failure.
if (( $(clean | grep -acF "$tag loaded" || true) == 0 )); then
  echo "The running shell (pid $pid, started $started) never logged '$tag loaded':" >&2
  echo "it is not running the installed card. Restart it: omarchy-restart-shell" >&2
  exit 1
fi
echo "quickshell pid $pid (started $started), card build $build"

ticks() { awk '{print $14 + $15}' "/proc/$pid/stat"; }
state() { { clean | grep -aF "$tag live=" || true; } | tail -1 | sed -E 's/.*live=(true|false).*/\1/'; }
turns() { clean | grep -acF "$tag turn done" || true; }

turns0=$(turns)
printf '%-8s %6s %8s %-12s %-5s %s\n' time cpu% bat_mA status card turns
prev=$(ticks); t0=$SECONDS
lines0=$(clean | grep -acF "$tag live=" || true)
rows=()
t=0
while (( SECONDS - t0 < DUR )); do
  sleep "$STEP"
  if [[ ! -r /proc/$pid/stat || $(pgrep -x quickshell | head -1) != "$pid" ]]; then
    echo "quickshell $pid went away (restarted?): stopping" >&2; break
  fi
  now=$(ticks)
  cpu=$(awk -v d=$((now - prev)) -v hz="$HZ" -v s="$STEP" 'BEGIN{printf "%.1f", 100*d/hz/s}')
  prev=$now
  ma=$(( $(cat $BAT/current_now) / 1000 ))
  st=$(cat $BAT/status) card=$(state) t=$(( $(turns) - turns0 ))
  card=${card:-unknown}
  # The card came on or went off during this window: its CPU belongs to
  # neither state.
  lines=$(clean | grep -acF "$tag live=" || true)
  (( lines != lines0 )) && card=mixed
  lines0=$lines
  printf '%-8s %6s %8s %-12s %-5s %s\n' "$(date +%T)" "$cpu" "$ma" "$st" "$card" "$t"
  rows+=("$cpu $ma $st $card")
done

echo
# The turn count as last sampled: after a restart the log belongs to another
# shell.
printf '%s\n' "${rows[@]}" | awk -v turns="$t" '
  { c[$4]++; cpu[$4] += $1
    if ($3 == "Discharging") { b[$4] += $2; nb[$4]++ } else charging++ }
  END {
    for (k in c) {
      printf "card %-7s: quickshell %.1f%% CPU avg over %d samples", k, cpu[k]/c[k], c[k]
      if (nb[k]) printf "; battery %d mA avg over %d on-battery samples\n", b[k]/nb[k], nb[k]
      else print "; no on-battery samples"
    }
    if (charging) printf "(%d samples taken while charging: left out of the battery averages)\n", charging
    printf "page turns during the run: %d\n", turns
  }'
