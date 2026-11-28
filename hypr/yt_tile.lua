-- Video tile: a YouTube (or any yt-dlp) video in its own window with nothing
-- but the video, tiling like any other window, with a hotkey to float and pin
-- it across every workspace.
--
--   Super+Alt+Y  open the focused browser tab's video, or the link on the
--                clipboard, in the video tile
--   Super+Alt+P  toggle the video tile between tiled and floating + pinned
--
-- Loaded from ~/.config/hypr/hyprland.lua with require("hypr.yt_tile").

local bin = (os.getenv("HOME") or "") .. "/.local/bin/"

-- A normal browser window carries Omarchy's chromium-based-browser tag. Web
-- apps (like Super+Shift+Y's YouTube) don't: their class is the browser's
-- name plus the site, such as chrome-youtube.com__-Default.
local function is_browser(window)
  if not window then
    return false
  end
  for _, tag in ipairs(window.tags or {}) do
    if tag:gsub("%*$", "") == "chromium-based-browser" then
      return true
    end
  end
  local class = window.class or ""
  return class:match("^chrome%-") ~= nil or class:match("^brave%-") ~= nil or class:match("^msedge%-") ~= nil
end

local function open_video_tile()
  if is_browser(hl.get_active_window()) then
    -- Omarchy's bundled Copy URL extension puts the tab's URL on the clipboard
    -- on Alt+Shift+L. Explicit mods keep the held Super+Alt out of the chord.
    hl.dispatch(hl.dsp.send_key_state({ mods = "ALT SHIFT", key = "L", state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = "ALT SHIFT", key = "L", state = "up" }))
    end, { timeout = 50, type = "oneshot" })
    -- Give the extension a moment to write the clipboard.
    hl.timer(function()
      hl.exec_cmd(bin .. "yt-tile")
    end, { timeout = 400, type = "oneshot" })
  else
    hl.exec_cmd(bin .. "yt-tile")
  end
end

o.bind_commands[open_video_tile] = bin .. "yt-tile"
o.bind("SUPER + ALT + Y", "Video tile (browser tab or clipboard link)", open_video_tile)
o.bind("SUPER + ALT + P", "Video tile: float & pin / tile", bin .. "yt-tile-float")

-- Tiles by default; keep the video's shape when resized as a float.
o.window("^yt-tile$", { keep_aspect_ratio = true })

-- Floating and pinned windows (the video tile, or anything popped out with
-- Super+O) trip two Hyprland rules: a pinned window can't go fullscreen, and
-- directional focus won't cross between floating and tiled windows. These
-- wrap Omarchy's own keys and only step in where Hyprland would do nothing.

local function has_tag(window, name)
  for _, tag in ipairs(window.tags or {}) do
    if tag:gsub("%*$", "") == name then
      return true
    end
  end
  return false
end

-- Super+F: unpin first, and pin again on leaving fullscreen.
local function fullscreen()
  local window = hl.get_active_window()
  if window and window.pinned and (window.fullscreen or 0) == 0 then
    local target = "address:" .. window.address
    hl.dispatch(hl.dsp.window.pin({ window = target }))
    hl.dispatch(hl.dsp.window.tag({ window = target, tag = "+repin" }))
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", window = target }))
  else
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen" }))
  end
end

hl.on("window.fullscreen", function(window)
  if not (window and has_tag(window, "repin")) then
    return
  end
  local target = "address:" .. window.address
  hl.timer(function()
    local current = hl.get_window(target)
    if current and (current.fullscreen or 0) == 0 and not current.pinned then
      hl.dispatch(hl.dsp.window.tag({ window = target, tag = "-repin" }))
      hl.dispatch(hl.dsp.window.pin({ window = target }))
    end
  end, { timeout = 1, type = "oneshot" })
end)

o.bind_expressions[fullscreen] = 'hl.dsp.window.fullscreen({ mode = "fullscreen" })'
o.rebind("SUPER + F", "Full screen", fullscreen)

-- Super+arrows: when Hyprland's own move goes nowhere, focus the nearest
-- window that way, floating or tiled.
local DIRECTIONS = { l = { -1, 0 }, r = { 1, 0 }, u = { 0, -1 }, d = { 0, 1 } }

local function centre(window)
  return window.at.x + window.size.x / 2, window.at.y + window.size.y / 2
end

local function focus_towards(direction)
  local dx, dy = DIRECTIONS[direction][1], DIRECTIONS[direction][2]
  local function focus()
    local before = hl.get_active_window()
    hl.dispatch(hl.dsp.focus({ direction = direction }))
    local after = hl.get_active_window()
    if not before or (after and after.address ~= before.address) then
      return
    end

    local workspace = hl.get_active_workspace()
    local bx, by = centre(before)
    local best, best_score
    for _, window in ipairs(hl.get_windows()) do
      local here = window.pinned or (window.workspace and workspace and window.workspace.id == workspace.id)
      if here and window.address ~= before.address and window.mapped and not window.hidden then
        local x, y = centre(window)
        local along = (x - bx) * dx + (y - by) * dy
        local across = math.abs((x - bx) * dy) + math.abs((y - by) * dx)
        local score = along + 2 * across
        if along > 0 and (not best_score or score < best_score) then
          best, best_score = window, score
        end
      end
    end
    if best then
      hl.dispatch(hl.dsp.focus({ window = "address:" .. best.address }))
    end
  end
  o.bind_expressions[focus] = string.format('hl.dsp.focus({ direction = "%s" })', direction)
  return focus
end

o.rebind("SUPER + LEFT", "Focus on left window", focus_towards("l"))
o.rebind("SUPER + RIGHT", "Focus on right window", focus_towards("r"))
o.rebind("SUPER + UP", "Focus on above window", focus_towards("u"))
o.rebind("SUPER + DOWN", "Focus on below window", focus_towards("d"))

-- Reachable from `hyprctl repl`, e.g. yt_tile.focus("r")(), for testing.
yt_tile = { fullscreen = fullscreen, focus = focus_towards }
