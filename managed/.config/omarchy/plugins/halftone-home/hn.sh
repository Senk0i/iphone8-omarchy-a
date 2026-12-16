#!/bin/bash
# hn.sh <cache.json>: Hacker News' top 4 stories from its public Firebase API
# (no key), written atomically as
#   {"fetchedAt": ms, "stale": false, "stories": [{id, title, score, comments, time, url}]}
# If the fetch fails, the stories already cached stay, marked stale.
set -u
out=$1
tmp=$(mktemp "${out}.XXXXXX") || exit 1
trap 'rm -f "$tmp"' EXIT
api=https://hacker-news.firebaseio.com/v0
get() { curl -fsS -m 10 -A "Mozilla/5.0" "$1"; }
now=$(($(date +%s%N) / 1000000))

if ids=$(get "$api/topstories.json") && ids=$(jq -r '.[:4][]' <<<"$ids" 2>/dev/null) && [ -n "$ids" ]; then
  items=()
  for id in $ids; do
    it=$(get "$api/item/$id.json") || { items=(); break; }
    items+=("$it")
  done
  if (( ${#items[@]} == 4 )); then
    printf '%s\n' "${items[@]}" | jq -s --argjson at "$now" '{fetchedAt: $at, stale: false, stories: [.[] | {
        id, title, score, comments: (.descendants // 0), time, url: (.url // ("https://news.ycombinator.com/item?id=" + (.id|tostring)))
      }]}' > "$tmp" && mv "$tmp" "$out" && exit 0
  fi
fi

# failed: keep the last stories, marked stale
if [ -s "$out" ] && jq -e '.stories | length > 0' "$out" >/dev/null 2>&1; then
  jq '.stale = true' "$out" > "$tmp" && mv "$tmp" "$out"
fi
exit 1
