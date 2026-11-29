#!/bin/bash
# Remove what install.sh added, leaving Omarchy's own bindings in place.
set -euo pipefail

hypr="$HOME/.config/hypr"

rm -f "$HOME/.local/bin/yt-tile" "$HOME/.local/bin/yt-tile-float" "$HOME/.local/bin/yt-tile-youtube" "$hypr/yt_tile.lua"

if grep -q 'require("hypr.yt_tile")' "$hypr/hyprland.lua"; then
  cp "$hypr/hyprland.lua" "$hypr/hyprland.lua.bak.$(date +%s)"
  sed -i '/^-- Video tile: Super+Alt+Y to open, Super+Alt+P to float & pin\.$/d; /^require("hypr\.yt_tile")$/d' "$hypr/hyprland.lua"
fi

hyprctl reload >/dev/null
echo "Video tile removed. Super+F, Super+arrows and Super+Shift+Y are back to Omarchy's defaults."
