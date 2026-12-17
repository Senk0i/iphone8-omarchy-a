#!/usr/bin/env bash
# The Sec page's facts, as one line of JSON on stdout. Local commands only.
#   radios   every wireless interface: its phy, mode, and whether the phy can
#            do monitor mode (the built-in brcmfmac cannot; an adapter might)
#   wifi     nearby networks from NetworkManager's scan cache (`sec.sh rescan`
#            asks NetworkManager for a fresh scan first)
#   lan      the Wi-Fi interface's address, gateway, and the neighbours the
#            kernel has seen (ip neigh: no packets sent)
#   tools    which security tools are installed
#   caps     capture files in ~/caps, newest first
set -uo pipefail
CAPS=${HALFTONE_CAPS:-$HOME/caps}

if [[ ${1:-} == rescan ]]; then
  nmcli dev wifi rescan >/dev/null 2>&1 && sleep 3
fi

# phys that list "* monitor" among their supported interface modes
mon_phys=$(iw list 2>/dev/null | awk '
  /^Wiphy / { phy = $2 }
  /Supported interface modes:/ { m = 1; next }
  m && /^\t\t \* / { if ($2 == "monitor") print phy; next }
  m { m = 0 }' | sort -u)

radios=$(iw dev 2>/dev/null | awk '
  /^phy#/ { phy = "phy" substr($1, 5) }
  $1 == "Interface" { name = $2 }
  $1 == "type" { print name "|" phy "|" $2 }')

wifi=$(nmcli -t -f IN-USE,SSID,BSSID,CHAN,SIGNAL,SECURITY dev wifi list --rescan no 2>/dev/null \
  | sed 's/\\:/\x1f/g')

iface=$(ip route show default 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "dev") { print $(i+1); exit } }')
ip4=$([[ -n $iface ]] && ip -4 -o addr show dev "$iface" scope global 2>/dev/null | awk '{ sub(/\/.*/, "", $4); print $4; exit }')
gw=$(ip route show default 2>/dev/null | awk '{ print $3; exit }')
neigh=$([[ -n $iface ]] && ip -4 neigh show dev "$iface" 2>/dev/null \
  | awk '$2 == "lladdr" && $NF != "FAILED" { print $1 "|" $3 "|" $NF }')

tools=""
for t in aircrack-ng airodump-ng nmap tcpdump tshark john hashcat; do
  command -v "$t" >/dev/null 2>&1 && tools+="$t"$'\n'
done

caps=$(find "$CAPS" -maxdepth 1 -type f \( -name '*.cap' -o -name '*.pcap' -o -name '*.pcapng' -o -name '*.hc22000' \) \
  -printf '%T@|%s|%f\n' 2>/dev/null | sort -t'|' -k1,1nr | head -n 6)

jq -nc --arg mon "$mon_phys" --arg radios "$radios" --arg wifi "$wifi" \
       --arg iface "$iface" --arg ip "$ip4" --arg gw "$gw" --arg neigh "$neigh" \
       --arg tools "$tools" --arg caps "$caps" --arg capsDir "$CAPS" '
  def lines: split("\n") | map(select(. != ""));
  ($mon | lines) as $mp |
  { radios: [$radios | lines[] | split("|") | {name: .[0], phy: .[1], mode: .[2], monitor: (.[1] as $p | $mp | index($p) != null)}],
    monitorPhys: $mp,
    wifi: [$wifi | lines[] | split(":") | map(gsub("\u001f"; ":")) |
           {inUse: (.[0] == "*"), ssid: .[1], bssid: .[2], chan: (.[3] | tonumber? // 0),
            signal: (.[4] | tonumber? // 0), security: .[5]}]
          | sort_by(-.signal),
    lan: { iface: $iface, ip: $ip, gw: $gw,
           hosts: [$neigh | lines[] | split("|") | {ip: .[0], mac: .[1], state: .[2]}] },
    tools: ($tools | lines),
    capsDir: $capsDir,
    caps: [$caps | lines[] | split("|") | {at: (.[0] | tonumber | floor), size: (.[1] | tonumber), name: .[2]}] }'
