#!/bin/bash
# Builds the CrazyGames upload: a copy of web/ whose index.html loads the CrazyGames SDK v3 and sets window.PLATFORM.
# Usage: build.sh          -> full launch build with ads   -> play-release/ArcaneFusion-crazygames.zip
#        build.sh basic    -> "Basic launch" build, NO ads  -> play-release/ArcaneFusion-crazygames-basic.zip
#        build.sh soon     -> Basic launch, shop/deal/ad buttons shown but they say "Not connected to server yet" -> ArcaneFusion-crazygames-soon.zip
# CrazyGames does not accept archives: unzip and drag index.html + assets + sprites into the upload zone.
set -e
cd "$(dirname "$0")/../.."
MODE=${1:-full}
NAME=ArcaneFusion-crazygames; ADS=""
if [ "$MODE" = "basic" ]; then NAME=ArcaneFusion-crazygames-basic; ADS=' window.CG_ADS = false;'; fi
if [ "$MODE" = "soon" ]; then NAME=ArcaneFusion-crazygames-soon; ADS=' window.CG_ADS = false; window.CG_SOON = true;'; fi
OUT=play-release/crazygames-build-$MODE
rm -rf "$OUT" && mkdir -p "$OUT"
cp -r web/assets web/sprites "$OUT"/
python3 - "$OUT/index.html" "$ADS" <<'PY'
import sys
s = open("web/index.html", encoding="utf-8").read()
tag = '<script src="https://sdk.crazygames.com/crazygames-sdk-v3.js"></script>\n<script>window.PLATFORM = "crazygames";' + sys.argv[2] + '</script>\n'
i = s.index("<script>")
s = s[:i] + tag + s[i:]
open(sys.argv[1], "w", encoding="utf-8").write(s)
PY
find "$OUT" -name ".DS_Store" -delete
rm -f play-release/$NAME.zip
(cd "$OUT" && zip -qr ../$NAME.zip index.html assets sprites)
echo "built play-release/$NAME.zip ($(du -h play-release/$NAME.zip | cut -f1), $(find "$OUT" -type f | wc -l) files)"
