# Video tile for Omarchy

Watch YouTube in a window that is nothing but the video. It fills its tile at
any size, follows the tiling layout as it changes, and turns into a
picture-in-picture overlay on every workspace with one keyboard shortcut.

Built for [Omarchy](https://omarchy.org/) (Hyprland), using mpv and yt-dlp,
which Omarchy already ships.

![A YouTube video filling the bottom-left tile of an Omarchy desktop, beside a browser and two terminals](docs/images/tile.jpg)

## Why

YouTube's page doesn't suit a tiling window manager. As a tile gets smaller,
the video shrinks inside a page built for a full browser window, surrounded by
sidebars, comments and recommendations. YouTube's fullscreen fixes that by
taking over the whole screen, which defeats the point of tiling. What I wanted
was the video filling its tile at all times, whatever size the tile is.

Picture-in-picture had the same problem. The browser's version needs right
clicks on the player, then gives you a window that doesn't follow Omarchy's
rules. I wanted it entirely on the keyboard.

## In action

**Before:** YouTube's web app in a tile (top right). The video is a small box
in a page of search bars, titles and buttons.

![Before: YouTube's web app in the top-right tile, the video a small box inside the page](docs/images/before.jpg)

**After:** the video tile, which is nothing but the video. Make the tile
narrower and the video still fills it, with controls that fade out once you
stop moving the mouse.

![After: a narrower video tile at the bottom left, still filled by the video](docs/images/tile-small.jpg)

**Picture-in-picture:** `Super + Alt + P` floats the video in the top-right
corner, sized to its shape and pinned to every workspace. Press it again to
put it back in a tile.

![Picture-in-picture: the video floating in the top-right corner over a terminal](docs/images/pip.jpg)

## What it does

- **Opens the video you're watching in its own window.** From a YouTube tab,
  or Omarchy's YouTube web app (`Super + Shift + Y`), press `Super + Alt + Y`.
  It carries on from where you were and pauses the browser's copy. From
  anywhere else, it plays a YouTube link you've copied.
- **Fills the tile and nothing else.** No page, no sidebar. The video resizes
  with the tile as the layout changes.
- **Picture-in-picture from the keyboard.** `Super + Alt + P` floats the video
  in the top-right corner, sized to the video's shape and pinned so it follows
  you across workspaces. Press it again to put it back in a tile on the
  workspace you're on.
- **Simple controls sized for small windows.** A large play/pause in the
  middle, a full-width seek bar, the time and mute. They scale with the window
  and fade out while the video plays.
- **No black bars when floating.** However a floating video window is resized,
  it snaps to the video's shape. In a tile the layout sets the shape, so `c`
  zooms the video to fill it, cutting away at most 20% of the picture: a
  near-16:9 tile fills completely, a tall one still shows most of the video.
- **One video window.** Opening another video replaces the current one,
  keeping the window's place and its floating or tiled state.

## Install

### The easy way: hand it to your AI coding agent

Every Omarchy setup is a little different: your own keybindings, browser,
monitors and config tweaks. The smoothest install is to point your AI coding
agent (Claude Code, or whichever you use) at this repo and let it fit the code
to your machine. Something like:

> Install https://github.com/typedformiles/Omarchy-Dynamic-Youtube on my Omarchy
> setup. Read the README and the code first. Check the keybindings it adds
> and wraps against my existing bindings and tell me about any clashes, then
> install it and test that it works.

A good agent will check `omarchy menu keybindings --print` for clashes, adapt
the keys if you've already used them, and validate the Hyprland config after.
Ask it to change anything you like along the way: different keys, a bigger
picture-in-picture window, another corner.

### Manually

```sh
git clone https://github.com/typedformiles/Omarchy-Dynamic-Youtube.git ~/Omarchy-Dynamic-Youtube
cd ~/Omarchy-Dynamic-Youtube
./install.sh
```

The installer:

- links `bin/yt-tile`, `bin/yt-tile-float` and `bin/yt-tile-youtube` into
  `~/.local/bin`
- links `hypr/yt_tile.lua` into `~/.config/hypr`
- adds `require("hypr.yt_tile")` to the end of `~/.config/hypr/hyprland.lua`,
  backing the file up first
- reloads Hyprland and checks for config errors

Everything is linked rather than copied, so keep the cloned folder where it
is; edits to it take effect straight away. It's safe to run again.

`./uninstall.sh` removes the links and the `require` line, and puts
`Super + F` and `Super + arrows` back to Omarchy's defaults.

### Requirements

- Omarchy 4.5 or 4.6, with the Lua Hyprland config
  (`~/.config/hypr/hyprland.lua`). See [Omarchy versions](#omarchy-versions).
  Older Omarchy releases that use `hyprland.conf` will need the bindings
  translated.
- `mpv`, `yt-dlp`, `socat`, `jq` and `wl-clipboard`, all included in Omarchy.
- A Chromium-based browser with Omarchy's bundled Copy URL extension, for
  grabbing the current tab's video. Copying a link by hand works with any
  browser.
- Chromium, for grabbing the video from the YouTube web app
  (`Super + Shift + Y`) when your default browser is Google Chrome, as it is
  from Omarchy 4.6. Install it with `omarchy install browser chromium`. See
  [Known limits](#known-limits).

### Omarchy versions

Developed on Omarchy 4.5 (Hyprland 0.56, mpv 0.41) and updated for Omarchy
4.6, tested on its release candidate (Hyprland 0.57, mpv 0.42). Omarchy 4.6
changed two things that the video tile now works around:

- **Google Chrome is the default browser.** Chrome doesn't pass extension
  shortcuts to web app windows, so Omarchy's Copy URL (`Alt + Shift + L`)
  can't read the YouTube web app's URL there. `Super + Shift + Y` now opens
  the YouTube web app in Chromium when it's installed, where Copy URL works.
  A normal Chrome tab is fine either way.
- **mpv 0.42 with Hyprland 0.57.** A window that exists before its video, as
  the video tile's does, sets up colour management twice, and Hyprland closes
  it with "CM Surface already exists" before the video starts.
  `target-colorspace-hint=no` in `mpv/yt-tile.conf` avoids that.

Both changes are written to be harmless on 4.5: Chromium is already the
default browser there, so `Super + Shift + Y` opens the same web app as
before, and mpv 0.41 has the same option. Since upgrading I've only been able
to test on 4.6, so if something breaks on 4.5, please open an issue.

## Keybindings

| Key | What it does |
| --- | --- |
| `Super + Alt + Y` | Open the focused browser tab's video, or a copied link, in the video window |
| `Super + Alt + P` | Toggle picture-in-picture: floating and pinned to every workspace, or back to a tile |
| `Super + Shift + Y` | Omarchy's YouTube web app, opened in Chromium when it's installed (see below) |
| `Super + F` | Fullscreen. Wrapped so it also works on a pinned window (see below) |
| `Super + arrows` | Move focus. Wrapped so it also reaches into and out of floating windows (see below) |

**Why these keys:** `Super + Alt + Y` sits next to Omarchy's
`Super + Shift + Y`, which opens the YouTube web app: browse with one, send the
video to its own window with the other. `P` is for picture-in-picture. Neither
is bound in Omarchy's defaults; if you've used them yourself, change them in
`hypr/yt_tile.lua`.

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

## Why Super + F and Super + arrows are wrapped

Picture-in-picture means a window that is both **floating** and **pinned** (on
every workspace). Two of Hyprland's own rules then get in the way:

1. **A pinned window can't go fullscreen.** Hyprland ignores `Super + F` on it,
   so the floating video could never be made big again without first
   unfloating it.
2. **Directional focus doesn't cross between floating and tiled windows.**
   With the video floating over a tiled window, `Super + ←` / `→` couldn't
   move focus to or from the video, even on the same workspace.

So `hypr/yt_tile.lua` replaces Omarchy's bindings for those keys with versions
that step in only where Hyprland would otherwise do nothing:

- `Super + F` on a pinned window unpins it and goes fullscreen; leaving
  fullscreen pins it again in the same place and size.
- `Super + arrows` first do Hyprland's normal focus move. If focus didn't
  change, they focus the nearest window in that direction, floating or tiled.

Everywhere else both keys behave exactly like Omarchy's defaults. As a bonus,
this also fixes the same two problems for windows popped out with Omarchy's
`Super + O` (pop out: float and pin), which hits the same rules.

## How it works

The video plays in [mpv](https://mpv.io/), which streams YouTube through
[yt-dlp](https://github.com/yt-dlp/yt-dlp) and draws nothing but the video.

| File | Role |
| --- | --- |
| `bin/yt-tile` | Starts mpv with the Wayland app id `yt-tile` and an IPC socket, or hands the URL to the video window already open |
| `bin/yt-tile-float` | Toggles picture-in-picture: float, size to the video, park in the corner, pin, or undo all of that |
| `bin/yt-tile-youtube` | Opens the YouTube web app in Chromium if it's installed, otherwise in the default browser |
| `hypr/yt_tile.lua` | Hyprland keybindings and window rule, plus the `Super + F` and `Super + arrows` wrappers |
| `mpv/yt-tile-osc.lua` | The on-screen controls, replacing mpv's own |
| `mpv/yt-tile-fit.lua` | Snaps a floating window to the video's shape; the `c` crop toggle and its 20% cap (`MAX_CROP`) |
| `mpv/yt-tile-errors.lua` | Says why in a notification when a link can't be played |
| `mpv/yt-tile.conf` | mpv options |

In a browser window, `Super + Alt + Y` first sends `Alt + Shift + L` to
Omarchy's Copy URL extension, which puts the tab's URL on the clipboard.
`yt-tile` waits up to 1.5 seconds for it to answer; if the browser doesn't, it
says so and puts your clipboard back, rather than playing whatever was copied
before. Web app windows such as `Super + Shift + Y`'s YouTube are recognised
by their window class (`chrome-…`), since they lack Omarchy's browser tag.

The URL is only the page's address, so the playback position comes from the
browser's media controls instead. Chromium-based browsers publish what's
playing over MPRIS, the desktop's media-player interface, as
`org.mpris.MediaPlayer2.chromium.instance<pid>`. `yt-tile` finds the one
belonging to the focused window, checks its title matches the window's, pauses
it, and starts mpv at its position. If no matching player turns up (nothing is
playing, or the video is in another tab), the video starts from the
beginning.

## Options

- **Quality:** `mpv/yt-tile.conf` caps video at 1080p and skips AV1, which
  many laptops can't decode in hardware.
- **Signed-in videos:** uncomment the `cookies-from-browser` line in
  `mpv/yt-tile.conf` for members-only or age-restricted videos.
- **Picture-in-picture size and margin:** `yt-tile-float [WIDTH] [MARGIN]`
  (default `640 40`); change the binding in `hypr/yt_tile.lua`.
- **Crop limit:** `MAX_CROP` in `mpv/yt-tile-fit.lua`.
- **A second video window:** `yt-tile --new URL` opens another instead of
  replacing the current video.

## Known limits

- Grabbing the current tab needs a Chromium-based browser with Omarchy's Copy
  URL extension. With Firefox, copy the link and press `Super + Alt + Y`.
- Google Chrome doesn't pass extension shortcuts to web app windows, so the
  Copy URL extension can't read a Chrome web app's URL (Omarchy's own
  `Alt + Shift + L` doesn't work there either). Chromium's web apps don't have
  this problem, so `Super + Shift + Y` opens the YouTube web app in Chromium
  when it's installed, and in your default browser otherwise. In Chrome,
  `Super + Alt + Y` still works from a normal tab. Chromium keeps its own
  sign-ins, so sign in to YouTube there once.
- A tile's shape comes from the layout, so a tile that doesn't match the
  video's shape shows black bars unless you crop with `c`.

## License

[MIT](LICENSE)
