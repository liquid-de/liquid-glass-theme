#!/usr/bin/env bash
# Builds the "LiquidGlass" icon theme (icons/LiquidGlass) from icons-src/ and icons-src/icons.map.
# It holds only the custom app icons and inherits everything else from WhiteSur-dark.
# "LiquidGlass-Light" (icons/LiquidGlass-Light) shares those app icons through a symlink and
# inherits from WhiteSur-light, whose symbolic icons are dark, for light mode.
# Needs ImageMagick 7 (magick). Run it again after adding an icon or a name to icons.map.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/icons-src"
OUT="$ROOT/icons/LiquidGlass"
OUT_LIGHT="$ROOT/icons/LiquidGlass-Light"
SIZES=(16 22 24 32 48 64 96 128 256)

command -v magick >/dev/null || { echo "build-icons: ImageMagick 7 (magick) is required" >&2; exit 1; }

rm -rf -- "$OUT"
mkdir -p "$OUT"

dirs=()
for s in "${SIZES[@]}"; do dirs+=("apps/$s"); mkdir -p "$OUT/apps/$s"; done

while read -r file names; do
    [[ -z "$file" || "$file" == \#* ]] && continue
    [[ -f "$SRC/$file" ]] || { echo "build-icons: missing $SRC/$file" >&2; exit 1; }
    read -ra names <<<"$names"
    main="${names[0]}"
    # Sources are ~206 px and not always square: centre them on a square transparent canvas first.
    side=$(magick identify -format '%[fx:max(w,h)]' "$SRC/$file")
    for s in "${SIZES[@]}"; do
        magick "$SRC/$file" -background none -gravity center -extent "${side}x${side}" \
            -filter Lanczos -resize "${s}x${s}" -strip "PNG32:$OUT/apps/$s/$main.png"
        for alias in "${names[@]:1}"; do
            ln -sf "$main.png" "$OUT/apps/$s/$alias.png"
        done
    done
    echo "$file -> ${names[*]}"
done <"$SRC/icons.map"

# index_theme name comment inherits
index_theme() {
    echo "[Icon Theme]"
    echo "Name=$1"
    echo "Comment=$2"
    echo "Inherits=$3"
    echo "Example=utilities-terminal"
    echo "DesktopDefault=48"
    echo "PanelDefault=48"
    echo "Directories=$(IFS=,; echo "${dirs[*]}")"
    for s in "${SIZES[@]}"; do
        echo
        echo "[apps/$s]"
        echo "Size=$s"
        echo "Context=Applications"
        echo "Type=Fixed"
    done
}

index_theme "Liquid Glass" "Custom macOS-style app icons on top of WhiteSur-dark" \
    "WhiteSur-dark,breeze-dark,hicolor" >"$OUT/index.theme"

rm -rf -- "$OUT_LIGHT"
mkdir -p "$OUT_LIGHT"
ln -s ../LiquidGlass/apps "$OUT_LIGHT/apps"
index_theme "Liquid Glass Light" "Custom macOS-style app icons on top of WhiteSur-light" \
    "WhiteSur-light,breeze,hicolor" >"$OUT_LIGHT/index.theme"

echo "Built $OUT and $OUT_LIGHT"
