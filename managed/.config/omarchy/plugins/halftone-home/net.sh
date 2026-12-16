#!/usr/bin/env bash
# The net panel's facts, as one line of JSON on stdout. Local commands only,
# nothing leaves the phone; a few milliseconds, run only while the panel shows.
#   wifi    interface, signal (dBm) and bitrate, from `iw dev <if> link`
#           (the network's name is not read)
#   ip      the Wi-Fi interface's IPv4 address (the card hides it until tapped)
#   ssh     established connections to port 22
#   login   the last login lastlog2 recorded (sshd here records none)
#   ports   TCP ports listening, with the process name where ss may show it
set -uo pipefail
iface=$(iw dev 2>/dev/null | awk '$1 == "Interface" { print $2; exit }')
signal= rate=
if [[ -n $iface ]]; then
  link=$(iw dev "$iface" link 2>/dev/null)
  signal=$(awk '/signal:/ { print $2; exit }' <<<"$link")
  rate=$(awk '/tx bitrate:/ { print $3; exit }' <<<"$link")
fi
ip4=$([[ -n $iface ]] && ip -4 -o addr show dev "$iface" scope global 2>/dev/null | awk '{ sub(/\/.*/, "", $4); print $4; exit }')
ssh=$(ss -Htn state established '( sport = :22 )' 2>/dev/null | wc -l)
login=$(lastlog2 "$(id -un)" 2>/dev/null | awk 'NR == 2 { print $2 "|" $3 " " $4 " " $5 " " $6; exit }')
ports=$(ss -Htlnp 2>/dev/null | awk '{
  n = split($4, a, ":"); port = a[n]; name = ""
  if (match($0, /users:\(\("[^"]+"/)) name = substr($0, RSTART + 9, RLENGTH - 10)
  print port "|" name }' | sort -t'|' -k1,1n -u)

jq -nc --arg iface "$iface" --arg signal "$signal" --arg rate "$rate" --arg ip "$ip4" \
       --arg ssh "$ssh" --arg login "$login" --arg ports "$ports" '
  { iface: $iface,
    signal: ($signal | tonumber? // null),
    rate: ($rate | tonumber? // null),
    ip: $ip,
    ssh: ($ssh | tonumber? // 0),
    login: (if $login == "" then null else ($login | split("|") | {line: .[0], at: .[1]}) end),
    ports: [$ports | split("\n")[] | select(. != "") | split("|") | {port: (.[0] | tonumber? // .[0]), name: .[1]}] }'
