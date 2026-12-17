#!/usr/bin/env bash
# The Sec page's SWEEP: find live hosts on the Wi-Fi subnet, so `ip neigh`
# (read by sec.sh) lists them. nmap -sn when it is installed, otherwise one
# ping per address, 32 at a time. Only the local /24 (or smaller) is swept.
set -uo pipefail
iface=$(ip route show default 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "dev") { print $(i+1); exit } }')
cidr=$(ip -4 -o addr show dev "$iface" scope global 2>/dev/null | awk '{ print $4; exit }')
[[ -n $cidr ]] || exit 1
bits=${cidr#*/}
(( bits >= 24 )) || cidr="${cidr%.*}.0/24"     # never sweep more than 256 addresses

if command -v nmap >/dev/null; then
  nmap -sn -n -T4 "$cidr" >/dev/null 2>&1
  exit 0
fi
base=${cidr%.*}
for i in $(seq 1 254); do
  ping -c 1 -W 1 "$base.$i" >/dev/null 2>&1 &
  (( i % 32 == 0 )) && wait
done
wait
