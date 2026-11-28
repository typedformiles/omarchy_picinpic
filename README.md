# Video tile for Omarchy

Watch YouTube in a window that is nothing but the video: it fills its tile at
any size, follows the tiling layout as it changes, and becomes a
picture-in-picture overlay on every workspace with one keyboard shortcut.

## Why

YouTube's page doesn't suit a tiling window manager. As a tile gets smaller,
the video shrinks inside a page built for a full browser window, surrounded by
sidebars, comments and recommendations. YouTube's fullscreen fixes that by
taking over the whole screen, which defeats the point of tiling. What I wanted
was the video filling its tile at all times, whatever size the tile is.

Picture-in-picture had the same problem. The browser's version needs a right
click (two, on YouTube) on the player, then a window that doesn't follow
Omarchy's rules. I wanted it entirely on the keyboard.

## What it does

- **Opens the video you're watching in its own window.** From a YouTube tab,
  or the YouTube web app (`Super + Shift + Y`), press `Super + Alt + Y`. It
  carries on from where you were. From anywhere else, it plays a link you've
  copied.
- **Fills the tile and nothing else.** No page, no sidebar. The video resizes
  with the tile as the layout changes.
- **Picture-in-picture from the keyboard.** `Super + Alt + P` floats the video
  in the top-right corner, sized to the video's shape and pinned so it follows
  you across workspaces. Press it again to tile it on the workspace you're on.
- **Simple controls sized for small windows.** A large play/pause in the
  middle, a full-width seek bar, the time and mute. They scale with the window
  and fade out while the video plays.
- **No black bars when floating.** However a floating video window is resized,
  it snaps to the video's shape. In a tile, the layout sets the shape, so `c`
  zooms the video to fill it, cutting away at most 20% of the picture: a
  near-16:9 tile fills completely, a tall one still shows most of the video.
- **Reuses one window.** Opening another video replaces the current one,
  keeping the window's place and its floating or tiled state.

## Keys

| Key | What it does |
| --- | --- |
| `Super + Alt + Y` | Open the focused browser tab's video, or a copied link, in the video window |
| `Super + Alt + P` | Toggle picture-in-picture: floating and pinned to every workspace, or back to a tile |
| `Super + F` | Fullscreen, which now also works on a pinned window (see below) |
| `Super + arrows` | Move focus, which now also reaches into and out of floating windows |

In the video window:

| Input | What it does |
| --- | --- |
| Click the video | Play / pause |
| Click or drag the red bar | Seek |
| Click the speaker | Mute |
| `Space`, `←` / `→`, `m` | Pause, seek, mute |
| `c` | Zoom to fill a tile (cropping at most 20%), or fit it again |
| `q` | Close |
| `Super + drag` | Move the window when floating |

## Floating and pinned windows

Two Hyprland rules get in the way of a pinned picture-in-picture window: a
pinned window can't go fullscreen, and directional focus won't cross between
floating and tiled windows. This project wraps Omarchy's `Super + F` and
`Super + arrows` so that:

- `Super + F` on a pinned window unpins it and goes fullscreen; leaving
  fullscreen pins it again in the same place.
- `Super + arrows` fall back to the nearest window in that direction, floating
  or tiled, when Hyprland's own move goes nowhere.

Everywhere else both keys behave exactly as Omarchy's defaults. This also
helps anything popped out with Omarchy's `Super + O`.

## Requirements

[Omarchy](https://omarchy.org/) with its Lua Hyprland config, plus `mpv`,
`yt-dlp`, `socat`, `jq` and `wl-clipboard`, all of which Omarchy ships.
Grabbing the current tab's URL relies on Omarchy's bundled Copy URL extension
in Chromium.

## Install

```sh
./install.sh
```

This links `bin/*` into `~/.local/bin`, links `hypr/yt_tile.lua` into
`~/.config/hypr`, adds `require("hypr.yt_tile")` to
`~/.config/hypr/hyprland.lua` (backing it up first), then reloads Hyprland and
checks for config errors. It is safe to run again.

## How it works

The video plays in [mpv](https://mpv.io/), which streams YouTube through
yt-dlp and draws nothing but the video.

| File | Role |
| --- | --- |
| `bin/yt-tile` | Starts mpv with the Wayland app id `yt-tile` and an IPC socket, or hands the URL to the window already open |
| `bin/yt-tile-float` | Toggles picture-in-picture: float, size to the video, park in the corner, pin, or undo all of that |
| `hypr/yt_tile.lua` | Hyprland keybindings and window rule, plus the `Super + F` and `Super + arrows` wrappers |
| `mpv/yt-tile-osc.lua` | The on-screen controls, replacing mpv's own |
| `mpv/yt-tile-fit.lua` | Snaps a floating window to the video's shape; the `c` crop toggle and its 20% cap (`MAX_CROP`) |
| `mpv/yt-tile.conf` | mpv options |

In a browser window, `Super + Alt + Y` first sends `Alt + Shift + L` to
Omarchy's Copy URL extension, which puts the tab's URL, timestamp included, on
the clipboard. Web app windows such as `Super + Shift + Y`'s YouTube are
recognised by their class (`chrome-…`), since they lack Omarchy's browser tag.

## Options

- **Quality:** `mpv/yt-tile.conf` caps video at 1080p and skips AV1, which
  many laptops can't decode in hardware.
- **Signed-in videos:** uncomment the `cookies-from-browser` line in
  `mpv/yt-tile.conf` for members-only or age-restricted videos.
- **Picture-in-picture size:** `yt-tile-float [WIDTH] [MARGIN]` (default
  `640 40`); change the binding in `hypr/yt_tile.lua`.
- **A second video window:** `yt-tile --new URL` opens another instead of
  replacing the current video.
