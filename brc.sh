#!/bin/bash
set -euo pipefail

CACHE_ROOT=".brc-cache"
CURRENT=".dart_tool/build"

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "✗ not a git repo" >&2
  exit 1
fi

BRANCH=$(git branch --show-current)
if [ -z "$BRANCH" ]; then
  echo "✗ detached HEAD, no branch name, skip" >&2
  exit 0
fi

cmd="${1:-}"
SAVE_BRANCH="${2:-$BRANCH}"

case "$cmd" in
  save)
    BRANCH="$SAVE_BRANCH"
    if [ ! -d "$CURRENT" ]; then
      echo "✗ no $CURRENT to save, skip" >&2
      exit 0
    fi
    mkdir -p "$CACHE_ROOT"
    rm -rf "$CACHE_ROOT/$BRANCH"
    cp -r "$CURRENT" "$CACHE_ROOT/$BRANCH"
    echo "✓ saved cache for $BRANCH"
    ;;
  restore)
    if [ -d "$CACHE_ROOT/$BRANCH" ]; then
      rm -rf "$CURRENT"
      mkdir -p "$(dirname "$CURRENT")"
      cp -r "$CACHE_ROOT/$BRANCH" "$CURRENT"
      echo "✓ restored cache for $BRANCH"
    else
      echo "✗ no cache for $BRANCH, running build_runner..."
      dart run build_runner build --delete-conflicting-outputs
      "$0" save
    fi
    ;;
  clean)
    if [ ! -d "$CACHE_ROOT" ]; then
      echo "✓ nothing to clean"
      exit 0
    fi
    for dir in "$CACHE_ROOT"/*/; do
      b=$(basename "$dir")
      if ! git show-ref --quiet --verify "refs/heads/$b"; then
        rm -rf "$dir"
        echo "✓ removed stale cache: $b"
      fi
    done
    ;;
  *)
    echo "usage: $0 {save|restore|clean}" >&2
    exit 1
    ;;
esac
