#!/bin/bash
# Builds the CrazyGames upload: a copy of web/ whose index.html loads the CrazyGames SDK v3 and sets window.PLATFORM.
# Output: play-release/ArcaneFusion-crazygames.zip (upload the zip in the CrazyGames Developer Portal, "HTML5" game).
set -e
cd "$(dirname "$0")/../.."
OUT=play-release/crazygames-build
rm -rf "$OUT" && mkdir -p "$OUT"
cp -r web/assets web/sprites "$OUT"/
python3 - "$OUT/index.html" <<'PY'
import sys
s = open("web/index.html", encoding="utf-8").read()
tag = '<script src="https://sdk.crazygames.com/crazygames-sdk-v3.js"></script>\n<script>window.PLATFORM = "crazygames";</script>\n'
i = s.index("<script>")
s = s[:i] + tag + s[i:]
open(sys.argv[1], "w", encoding="utf-8").write(s)
PY
find "$OUT" -name ".DS_Store" -delete
rm -f play-release/ArcaneFusion-crazygames.zip
(cd "$OUT" && zip -qr ../ArcaneFusion-crazygames.zip index.html assets sprites)
echo "built play-release/ArcaneFusion-crazygames.zip ($(du -h play-release/ArcaneFusion-crazygames.zip | cut -f1), $(find "$OUT" -type f | wc -l) files)"
