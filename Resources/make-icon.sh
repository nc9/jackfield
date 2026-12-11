#!/bin/zsh
# Render Resources/icon.svg into Resources/Jackfield.icns (needs rsvg-convert).
set -euo pipefail
dir=${0:A:h}
set=$(mktemp -d)/Jackfield.iconset
mkdir -p $set
for s in 16 32 128 256 512; do
  rsvg-convert -w $s -h $s $dir/icon.svg -o $set/icon_${s}x${s}.png
  rsvg-convert -w $((s*2)) -h $((s*2)) $dir/icon.svg -o $set/icon_${s}x${s}@2x.png
done
iconutil -c icns $set -o $dir/Jackfield.icns
cp $set/icon_512x512@2x.png $dir/../docs/icon.png
echo "wrote $dir/Jackfield.icns"
