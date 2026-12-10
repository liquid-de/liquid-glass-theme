#!/usr/bin/env bash
# Copies the SDDM theme to DEST as real files (the checkout shares the glass components and the
# wallpaper with the lock screen through symlinks, which SDDM's own user couldn't follow).
#   tools/assemble-sddm-theme.sh DEST
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
dest="${1:?usage: $0 DEST}"
mkdir -p "$dest"
cp -rL --no-preserve=ownership "$ROOT/sddm/LiquidGlass/." "$dest/"
