#!/usr/bin/env bash
# Opened in foot by the Sec page's tiles: a short cheat sheet for the tool,
# then a shell in ~/caps (or the crack itself, for a capture file).
#   sec-tool.sh <aircrack|nmap|tcpdump|capture|caps>
#   sec-tool.sh crack <file>      aircrack-ng on a capture, with a wordlist
#                                 from ~/caps/wordlists (asked if several)
#   sec-tool.sh capture <iface>   airodump-ng on a monitor-capable adapter
set -uo pipefail
CAPS=${HALFTONE_CAPS:-$HOME/caps}
mkdir -p "$CAPS/wordlists"
cd "$CAPS" || exit 1
r=$'\e[31m' d=$'\e[2m' b=$'\e[1m' n=$'\e[0m'

need() {
  command -v "$1" >/dev/null && return 0
  echo "${r}$1 is not installed.${n}  sudo pacman -S ${2:-$1}"
  return 1
}
sheet() { printf '%s\n' "$@"; echo; }

case ${1:-caps} in
  aircrack)
    need aircrack-ng
    sheet "${b}aircrack-ng${n} ${d}(offline: crack captures made on a monitor-mode device)${n}" \
      "  aircrack-ng file.cap                     ${d}list the networks and handshakes in it${n}" \
      "  aircrack-ng -w wordlists/x.txt file.cap  ${d}crack WPA with a wordlist${n}" \
      "  aircrack-ng -b <bssid> -w <list> file.cap" \
      "  airdecap-ng -e <ssid> -p <pass> file.cap ${d}decrypt the capture once you know the key${n}" \
      "  aircrack-ng -J out file.cap              ${d}export for hashcat${n}" ;;
  nmap)
    need nmap
    sheet "${b}nmap${n} ${d}(only scan networks you own or are allowed to test)${n}" \
      "  nmap -sn 192.168.1.0/24       ${d}who is up${n}" \
      "  nmap -F <host>                ${d}top 100 ports${n}" \
      "  nmap -sV -p 22,80,443 <host>  ${d}service versions${n}" \
      "  sudo nmap -O <host>           ${d}OS guess${n}" ;;
  tcpdump)
    need tcpdump
    sheet "${b}tcpdump${n} ${d}(the built-in radio sees only this phone's own traffic)${n}" \
      "  sudo tcpdump -i wld0 -n                    ${d}watch${n}" \
      "  sudo tcpdump -i wld0 -w cap-\$(date +%F).pcap ${d}save to ~/caps${n}" \
      "  sudo tcpdump -i wld0 -n port 53            ${d}DNS only${n}" ;;
  capture)
    need airodump-ng aircrack-ng || { exec bash -i; }
    dev=${2:-}
    sheet "${b}capture${n} on ${dev:-?}" \
      "  sudo airmon-ng start $dev                         ${d}monitor mode${n}" \
      "  sudo airodump-ng ${dev}mon                        ${d}look around${n}" \
      "  sudo airodump-ng -c <ch> --bssid <ap> -w hs ${dev}mon ${d}catch a handshake into ~/caps${n}" \
      "  sudo airmon-ng stop ${dev}mon                     ${d}back to managed${n}" ;;
  crack)
    file=${2:?file}
    need aircrack-ng || exec bash -i
    mapfile -t lists < <(find "$CAPS/wordlists" -maxdepth 1 -type f | sort)
    if (( ${#lists[@]} == 0 )); then
      echo "No wordlist in $CAPS/wordlists. Put one there, then:"
      echo "  aircrack-ng -w wordlists/<list> '$file'"
      aircrack-ng "$file"
    else
      list=${lists[0]}
      if (( ${#lists[@]} > 1 )); then
        PS3="wordlist? "
        select list in "${lists[@]##*/}"; do [[ -n $list ]] && break; done
        list=$CAPS/wordlists/$list
      fi
      aircrack-ng -w "$list" "$file"
    fi ;;
  *)
    sheet "${b}~/caps${n}  ${d}captures (.cap .pcap .pcapng .hc22000) and wordlists/ — the Sec page lists the newest${n}" ;;
esac
exec bash -i
