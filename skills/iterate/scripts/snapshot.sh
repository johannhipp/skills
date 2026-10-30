#!/bin/sh
# Prints a git tree SHA of the full working state (tracked + untracked, minus ignored)
# without touching the real index, working tree, or refs.
set -eu
top=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "not a git repo" >&2; exit 1; }
cd "$top"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Seed with the real index for its stat cache; a fresh repo has none, which is fine.
cp "$(git rev-parse --git-path index)" "$tmp/index" 2>/dev/null || :
GIT_INDEX_FILE="$tmp/index" git add -A
GIT_INDEX_FILE="$tmp/index" git write-tree
