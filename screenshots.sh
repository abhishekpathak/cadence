#!/bin/bash
# Regenerates the README screenshots in docs/screenshots from `Cadence --snapshot` (2x renders).
# Needs ImageMagick (`brew install imagemagick`). Usage: ./screenshots.sh
set -euo pipefail
cd "$(dirname "$0")"
OUT=docs/screenshots
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
swift build
"$(swift build --show-bin-path)/Cadence" --snapshot "$TMP/snap"
mkdir -p "$OUT"

# Transparent rounded corners plus a soft drop shadow.
card() { # in out radius
  local w h; w=$(magick identify -format %w "$1"); h=$(magick identify -format %h "$1")
  magick -size "${w}x${h}" xc:none -fill white -draw "roundrectangle 0,0 $((w-1)),$((h-1)) $3,$3" "$TMP/m.png"
  magick "$1" -alpha set "$TMP/m.png" -compose DstIn -composite -compose Over \
    \( +clone -background black -shadow 26x24+0+12 \) +swap -background none -layers merge +repage "$2"
}

# Timer states: shave the snapshot's 20pt grey backdrop (40px at 2x), leaving just the window.
# Radius 44 = 2 x TimerView.radius.
for pair in 2-prompt:start 3-focus:focus 5-review:review 6-rest:rest; do
  magick "$TMP/snap/${pair%%:*}-light.png" -shave 40x40 +repage "$TMP/c.png"
  card "$TMP/c.png" "$OUT/${pair##*:}.png" 44
done

# Settings is rendered without window chrome: add a hairline edge and round it.
S="$TMP/snap/8-settings.png"
w=$(magick identify -format %w "$S"); h=$(magick identify -format %h "$S")
magick "$S" -fill none -stroke '#00000024' -strokewidth 2 -draw "roundrectangle 1,1 $((w-2)),$((h-2)) 20,20" "$TMP/s.png"
card "$TMP/s.png" "$OUT/settings.png" 20

echo "Wrote $OUT/{start,focus,review,rest,settings}.png"
