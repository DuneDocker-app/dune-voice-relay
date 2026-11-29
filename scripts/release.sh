#!/usr/bin/env bash
# Release checks and notes, used by CI and the release workflow.
#
#   scripts/release.sh check           the version in version.go has a CHANGELOG.md section
#   scripts/release.sh check <tag>     also: the tag is v<version> and that section has a date
#   scripts/release.sh notes <tag>     print that section's text
set -euo pipefail
cd "$(dirname "$0")/.."

usage() { sed -n '2,6p' scripts/release.sh | sed 's/^# \{0,1\}//'; exit 2; }
fail() { echo "$*" >&2; exit 1; }

# The text under "## <version> - ...", up to the next "## ".
section() {
  awk -v v="$1" '/^## /{on = ($2 == v); next} on' CHANGELOG.md | sed -e '/./,$!d'
}

cmd="${1:-}"
tag="${2:-}"
version="$(sed -n 's/^const version = "\(.*\)"$/\1/p' version.go)"
[[ "$version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || fail "version.go: bad version '$version'"

case "$cmd" in
  check)
    heading="$(awk -v v="$version" '/^## /{ if ($2 == v) print }' CHANGELOG.md)"
    [ -n "$heading" ] || fail "CHANGELOG.md has no section for $version"
    [ "$(wc -l <<<"$heading")" -eq 1 ] || fail "CHANGELOG.md has more than one section for $version"
    [ -n "$(section "$version")" ] || fail "CHANGELOG.md: the section for $version is empty"
    if [ -n "$tag" ]; then
      [ "$tag" = "v$version" ] || fail "tag $tag does not match version.go ($version)"
      [[ "$heading" =~ ^"## $version - "[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] \
        || fail "CHANGELOG.md: put the release date on '$heading'"
    fi
    echo "release check passed: $version" ;;
  notes)
    [ "$tag" = "v$version" ] || fail "tag '$tag' does not match version.go ($version)"
    section "$version" ;;
  *) usage ;;
esac
