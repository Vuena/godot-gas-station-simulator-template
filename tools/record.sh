#!/usr/bin/env bash
# Re-records docs/demo.gif and the screenshots with Godot's Movie Maker mode.
# Needs: a Godot 4 binary (set GODOT=...) with a real renderer (not --headless) and ffmpeg.
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
mkdir -p docs
# 30 seconds at 30 fps, rendered at 1920x1080; `--autopilot` makes scripts/autopilot.gd run the whole loop.
"$GODOT" --path . --resolution 1920x1080 --write-movie docs/_demo.avi --fixed-fps 30 --quit-after 900 -- --autopilot
ffmpeg -y -ss 0.3 -t 29.5 -i docs/_demo.avi \
  -vf "fps=10,scale=560:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=80:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle" \
  docs/demo.gif
ffmpeg -y -ss 13.0 -i docs/_demo.avi -frames:v 1 -update 1 -vf scale=1280:-1 docs/screenshot.png
ffmpeg -y -ss 8.0 -i docs/_demo.avi -frames:v 1 -update 1 -vf scale=1280:-1 docs/screenshot-2.png
ffmpeg -y -ss 29.5 -i docs/_demo.avi -frames:v 1 -update 1 -vf scale=1280:-1 docs/screenshot-3.png
rm docs/_demo.avi
