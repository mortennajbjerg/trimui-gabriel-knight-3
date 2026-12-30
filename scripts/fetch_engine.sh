#!/bin/bash
# Fetch upstream G-Engine at the commit this port is based on.
set -euo pipefail
P="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$P/work/gengine"
UPSTREAM="https://github.com/kromenak/gengine.git"
COMMIT="cb71f5e21a7e3bced91b841f906ead6f9c6bad81"

if [ ! -d "$SRC/.git" ]; then
    mkdir -p "$P/work"
    git clone "$UPSTREAM" "$SRC"
fi
git -C "$SRC" fetch origin --quiet || true
CUR="$(git -C "$SRC" rev-parse HEAD 2>/dev/null || true)"
if [ "$CUR" = "$COMMIT" ]; then
    if git -C "$SRC" diff --quiet; then
        echo "G-Engine source already at $COMMIT (clean)"
    else
        echo "G-Engine source already at $COMMIT (with local patches)"
    fi
else
    if ! git -C "$SRC" diff --quiet; then
        echo "ERROR: work/gengine has local modifications; clean it or remove work/gengine first." >&2
        exit 1
    fi
    git -C "$SRC" checkout --detach "$COMMIT"
    echo "G-Engine source checked out at $COMMIT"
fi
