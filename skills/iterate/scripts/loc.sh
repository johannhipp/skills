#!/bin/sh
# Usage: loc.sh <base_tree>
# Prints "+<added> −<removed> (<files> files)" for every change since <base_tree>
# (from snapshot.sh), committed or not, lockfiles excluded.
set -eu
[ $# -eq 1 ] || { echo "usage: loc.sh <base_tree>" >&2; exit 2; }
base=$1
cur=$("$(dirname "$0")/snapshot.sh")
cd "$(git rev-parse --show-toplevel)"
git diff --numstat "$base" "$cur" -- . \
  ':(exclude,glob)**/*.lock' \
  ':(exclude,glob)**/*.lockb' \
  ':(exclude,glob)**/package-lock.json' \
  ':(exclude,glob)**/pnpm-lock.yaml' \
  ':(exclude,glob)**/go.sum' |
  awk '{ f++; if ($1 != "-") { a += $1; r += $2 } }
       END { printf "+%d −%d (%d files)\n", a, r, f }'
