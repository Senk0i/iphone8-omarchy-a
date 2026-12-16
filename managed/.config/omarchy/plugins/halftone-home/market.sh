#!/usr/bin/env bash
# The watchlist's quotes, fetched once and written to a cache for the card:
#   market.sh <cache.json> <symbol>...
# From Yahoo Finance's chart endpoint (unofficial, no key): price, previous
# close and today's 15-minute closes for a sparkline. Delayed quotes.
# If a fetch fails, the last good values stay, marked stale, with the time
# they were fetched. The cache records the symbols it holds, so the card can
# tell a list it changed from a fresh one. Written atomically.
# Only public market data is requested; nothing about the phone is sent.
set -uo pipefail
out=${1:?cache path}; shift
(( $# )) || { echo "no symbols" >&2; exit 2; }
mkdir -p "$(dirname "$out")"
now=$(( $(date +%s) * 1000 ))
syms=$(printf '%s\n' "$@" | jq -Rsc 'split("\n") | map(select(. != ""))')
old=$(jq -c . "$out" 2>/dev/null) || old='{}'
[[ -n $old ]] || old='{}'

q='{}' ok=true
for s in "$@"; do
  url="https://query1.finance.yahoo.com/v8/finance/chart/${s//=/%3D}?range=1d&interval=15m"
  r=$(curl -fsS -m 12 -A 'Mozilla/5.0' "$url" 2>/dev/null) || { ok=false; break; }
  q=$(jq -c --arg s "$s" --argjson acc "$q" '
    .chart.result[0] as $r
    | if ($r == null or $r.meta.regularMarketPrice == null) then error("no quote") else
        $acc + {($s): {
          price: $r.meta.regularMarketPrice,
          prev: ($r.meta.chartPreviousClose // $r.meta.previousClose),
          time: (($r.meta.regularMarketTime // 0) * 1000),
          spark: [($r.indicators.quote[0].close // [])[] | select(. != null)]
        }}
      end' <<<"$r" 2>/dev/null) || { ok=false; break; }
done

jq -n --argjson old "$old" --argjson now "$now" --argjson ok "$ok" --argjson q "$q" --argjson syms "$syms" '
  { fetchedAt: $now,
    symbols: $syms,
    stocks: (if $ok then {at: $now, stale: false, q: $q}
             elif ($old.symbols == $syms and $old.stocks != null) then $old.stocks + {stale: true}
             else null end) }' > "$out.tmp" && mv -f "$out.tmp" "$out"
