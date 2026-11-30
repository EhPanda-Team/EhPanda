#!/usr/bin/env bash
#
# Read-only tag lookups on origin for the release workflows (D-27). Nothing here creates, moves or deletes a tag.
#
# Usage:
#   release-tag.sh beta <version> <commit>     prints the beta tag for <commit>: <version>-beta.<n>
#   release-tag.sh release <version> <commit>  fails when refs/tags/<version> names a commit other than <commit>
#   release-tag.sh verify <tag> <commit>       fails unless refs/tags/<tag> exists and names <commit>
#
# A beta is released under its own tag <version>-beta.<n>, never under the plain <version>. <n> is one above the
# highest one on the remote (1 when there is none); a beta tag already on <commit> is reused, so a rerun of the same
# commit makes no second tag. A release tag is created once, on the commit the run built, and never moved: a plain
# <version> tag on another commit stops the run before the build.

set -euo pipefail

mode="${1:-}"
name="${2:-}"
commit="${3:-}"

fail() {
  echo "::error::$1" >&2
  exit 1
}

version_re='^[0-9]+\.[0-9]+\.[0-9]+$'
tag_re='^[0-9]+\.[0-9]+\.[0-9]+(-beta\.[1-9][0-9]*)?$'
commit_re='^[0-9a-f]{40}$'

case "$mode" in
  beta | release)
    [[ "$name" =~ $version_re ]] || fail "The version '$name' is not x.y.z."
    ;;
  verify)
    [[ "$name" =~ $tag_re ]] || fail "The tag '$name' is not x.y.z or x.y.z-beta.<n>."
    ;;
  *)
    fail "Usage: release-tag.sh beta|release <version> <commit>, or release-tag.sh verify <tag> <commit>."
    ;;
esac
[[ "$commit" =~ $commit_re ]] || fail "The commit '$commit' is not a full lowercase commit hash."

# Prints "<tag name><TAB><commit>" for every tag in `git ls-remote` output. An annotated tag's peeled line
# (refs/tags/<name>^{}) is the commit it names, so it wins over the tag object's own line.
tag_commits() {
  awk -F '\t' '
    $2 ~ /^refs\/tags\// {
      ref = substr($2, 11)
      if (ref ~ /\^\{\}$/) {
        sub(/\^\{\}$/, "", ref)
        peeled[ref] = $1
      } else {
        plain[ref] = $1
      }
      seen[ref] = 1
    }
    END {
      for (ref in seen) {
        print ref "\t" ((ref in peeled) ? peeled[ref] : plain[ref])
      }
    }'
}

# The commit one tag names on origin, or nothing when the tag is absent. An exact ref pattern never returns the
# peeled line, so both spellings are asked for.
tag_commit() {
  local listing
  listing="$(git ls-remote --tags origin "refs/tags/$1" "refs/tags/$1^{}")" || fail "Could not read the tags on origin."
  printf '%s\n' "$listing" | tag_commits | awk -F '\t' -v tag="$1" '$1 == tag { print $2 }'
}

case "$mode" in
  beta)
    listing="$(git ls-remote --tags origin "refs/tags/$name-beta.*")" || fail "Could not read the tags on origin."
    pattern="^${name//./[.]}-beta[.]([1-9][0-9]*)\$"
    highest=0
    while IFS=$'\t' read -r tag tagged; do
      [[ -n "$tag" ]] || continue
      [[ "$tag" =~ $pattern ]] || continue
      if [[ "$tagged" == "$commit" ]]; then
        echo "$tag"
        exit 0
      fi
      if (( BASH_REMATCH[1] > highest )); then
        highest="${BASH_REMATCH[1]}"
      fi
    done < <(printf '%s\n' "$listing" | tag_commits)
    echo "$name-beta.$((highest + 1))"
    ;;
  release)
    tagged="$(tag_commit "$name")"
    if [[ -n "$tagged" && "$tagged" != "$commit" ]]; then
      fail "The tag $name is already on commit $tagged, not on $commit, the commit this run builds. A release tag is never moved: use a version that has no tag yet."
    fi
    echo "The tag $name is free or already on $commit."
    ;;
  verify)
    tagged="$(tag_commit "$name")"
    [[ -n "$tagged" ]] || fail "The tag $name is not on origin."
    [[ "$tagged" == "$commit" ]] || fail "The tag $name is on commit $tagged, not on $commit, the commit this run built."
    echo "The tag $name names $commit."
    ;;
esac
