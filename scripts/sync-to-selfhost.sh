#!/usr/bin/env bash
# Copies the relay from this repo into a Dune Docker checkout's runtime/voice-relay/, which must
# stay an identical copy. Only the files Git tracks here are copied, minus this repo's own
# README, changelog, license, docs, scripts and CI.
#
#   scripts/sync-to-selfhost.sh <dune-docker checkout>          copy, and delete files gone here
#   scripts/sync-to-selfhost.sh --check <dune-docker checkout>  list differences; exit 1 if any
set -euo pipefail

check=false
if [ "${1:-}" = "--check" ]; then
  check=true
  shift
fi
if [ $# -ne 1 ]; then
  sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
  exit 2
fi

src="$(cd "$(dirname "$0")/.." && pwd)"
dest="$(cd "$1" && pwd)/runtime/voice-relay"
[ -d "$dest" ] || { echo "$dest does not exist: is $1 a Dune Docker checkout?" >&2; exit 2; }

# The relay's files: tracked here, outside this repo's own extras.
mapfile -t files < <(git -C "$src" ls-files | grep -Ev '^(README\.md|CHANGELOG\.md|LICENSE|\.gitignore|docs/|scripts/|\.github/)')
[ "${#files[@]}" -gt 0 ] || { echo "no relay files found in $src" >&2; exit 2; }

diffs=0
for f in "${files[@]}"; do
  if ! cmp -s "$src/$f" "$dest/$f"; then
    diffs=$((diffs + 1))
    if $check; then
      echo "differs: $f"
    else
      mkdir -p "$(dirname "$dest/$f")"
      cp "$src/$f" "$dest/$f"
      echo "copied: $f"
    fi
  fi
done

# Files in the copy that this repo no longer has.
while IFS= read -r f; do
  rel="${f#"$dest"/}"
  case " ${files[*]} " in
    *" $rel "*) ;;
    *)
      diffs=$((diffs + 1))
      if $check; then
        echo "only in the copy: $rel"
      else
        rm "$f"
        echo "removed: $rel"
      fi ;;
  esac
done < <(find "$dest" -type f ! -path '*/testdata/*')

if $check; then
  [ "$diffs" -eq 0 ] && echo "runtime/voice-relay matches this repo" && exit 0
  exit 1
fi
echo "$diffs file(s) updated in $dest"
