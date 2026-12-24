#!/bin/sh
# Assembles tool/banner/out frames into doc/banner-{light,dark}.gif (needs ImageMagick).
set -e
cd "$(dirname "$0")/../.."
mkdir -p doc
for t in light dark; do
  magick -delay 5 -loop 0 tool/banner/out/${t}_*.png -layers Optimize doc/banner-$t.gif
done
ls -lh doc/banner-*.gif
