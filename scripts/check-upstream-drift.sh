#!/bin/bash
# Note: This code is purely AI-generated.
# Report whether upstream root projects have newer releases than the pins in upstreams.lock.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
lock="$HERE/upstreams.lock"
drift=0
latest_gh() {
  curl -fsSL "https://api.github.com/repos/$1/releases/latest" 2>/dev/null \
    | python3 -c "import sys,json; print(json.load(sys.stdin).get('tag_name',''))" 2>/dev/null
}
for repo in KernelSU-Next/KernelSU-Next topjohnwu/Magisk sidex15/susfs4ksu-module; do
  latest="$(latest_gh "$repo")"
  pinned="$(awk -F'|' -v r="$repo" '$1=="asset" && index($3,r) {print $4; exit}' "$lock")"
  if [ -n "$latest" ] && [ "$latest" != "$pinned" ]; then
    echo "DRIFT $repo: pinned=$pinned latest=$latest"
    drift=1
  else
    echo "ok    $repo: $pinned"
  fi
done
gl="$(curl -fsSL "https://gitlab.com/api/v4/projects/simonpunk%2Fsusfs4ksu/repository/branches/kernel-4.14" 2>/dev/null \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['commit']['id'])" 2>/dev/null)"
gp="77905b5a071e6f3669e3b1814cea30147c0801da"
if [ -n "$gl" ] && [ "$gl" != "$gp" ]; then
  echo "DRIFT susfs4ksu kernel-4.14: pinned=${gp:0:12} latest=${gl:0:12}"
  drift=1
else
  echo "ok    susfs4ksu kernel-4.14: ${gp:0:12}"
fi
exit "$drift"
