#!/bin/sh
# Assembles tool/banner/out frames into the repository's doc/banner-{light,dark}.gif (needs ImageMagick).
set -e
cd "$(dirname "$0")/../.."
DOC=../../doc
for t in light dark; do
  magick -delay 5 -loop 0 tool/banner/out/${t}_*.png -layers Optimize $DOC/banner-$t.gif
done
ls -lh $DOC/banner-*.gif
