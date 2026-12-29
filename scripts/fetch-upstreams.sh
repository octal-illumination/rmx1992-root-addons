#!/bin/bash
# Note: This code is purely AI-generated.
# Fetch pinned upstream assets into <outdir> and verify every SHA256.
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$HERE/prebuilts}"
shift || true
WANT=" $* "
LOCK="$HERE/upstreams.lock"
mkdir -p "$OUT"
rc=0
while IFS='|' read -r kind name url ref sha; do
  case "$kind" in ''|\#*) continue ;; asset) ;; *) continue ;; esac
  case "$WANT" in "  ") ;; *) case "$WANT" in *" $name "*) ;; *) continue ;; esac ;; esac
  dest="$OUT/$name"
  if [ -f "$dest" ] && [ "$(sha256sum "$dest" | awk '{print $1}')" = "$sha" ]; then
    echo "  ok   $name (cached)"
    continue
  fi
  echo "  fetch $name ($ref)"
  if curl -fsSL --retry 3 --connect-timeout 20 -o "$dest.part" "$url"; then
    mv "$dest.part" "$dest"
  else
    rm -f "$dest.part"
    echo "  FAIL download $name from $url" >&2
    rc=1
    continue
  fi
  got="$(sha256sum "$dest" | awk '{print $1}')"
  if [ "$got" = "$sha" ]; then
    echo "  OK   $name sha256=$got"
  else
    echo "  FAIL $name sha256=$got expected=$sha" >&2
    mv "$dest" "$dest.bad"
    rc=1
  fi
done < "$LOCK"
exit "$rc"
