#!/bin/bash
# Link the video tile into place. Safe to run again.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
hypr="$HOME/.config/hypr"

mkdir -p "$HOME/.local/bin"
for script in yt-tile yt-tile-float yt-tile-youtube; do
  ln -sfn "$repo/bin/$script" "$HOME/.local/bin/$script"
done

ln -sfn "$repo/hypr/yt_tile.lua" "$hypr/yt_tile.lua"

if ! grep -q 'require("hypr.yt_tile")' "$hypr/hyprland.lua"; then
  cp "$hypr/hyprland.lua" "$hypr/hyprland.lua.bak.$(date +%s)"
  printf '\n-- Video tile: Super+Alt+Y to open, Super+Alt+P to float & pin.\nrequire("hypr.yt_tile")\n' >>"$hypr/hyprland.lua"
fi

hyprctl reload >/dev/null
errors=$(hyprctl configerrors)
if [[ -n ${errors//[[:space:]]/} ]]; then
  echo "Hyprland config errors:" >&2
  echo "$errors" >&2
  exit 1
fi
echo "Video tile installed: Super+Alt+Y to open, Super+Alt+P to float & pin."
