-- yt-tile-fit: keep a floating video tile the exact shape of its video, so
-- there are no black bars. A tiled window's shape belongs to the layout, so
-- there `c` crops the video to fill the tile instead.

local mp = require("mp")
local utils = require("mp.utils")

local pending

local function run(args)
  return mp.command_native({
    name = "subprocess",
    args = args,
    capture_stdout = true,
    capture_stderr = true,
    playback_only = false,
  })
end

local function this_window()
  local result = run({ "hyprctl", "clients", "-j" })
  if result.status ~= 0 then
    return nil
  end
  local pid = mp.get_property_number("pid")
  for _, client in ipairs(utils.parse_json(result.stdout) or {}) do
    if client.pid == pid then
      return client
    end
  end
end

local function fit()
  pending = nil

  local dims = mp.get_property_native("osd-dimensions")
  local video = mp.get_property_native("video-params")
  if not (dims and video and video.aspect and dims.w > 0) then
    return
  end
  -- A few pixels of bar is rounding, not worth a resize.
  if dims.mt + dims.mb <= 3 and dims.ml + dims.mr <= 3 then
    return
  end
  if mp.get_property_bool("fullscreen") or (mp.get_property_number("panscan") or 0) > 0 then
    return
  end

  local window = this_window()
  if not (window and window.floating) then
    return
  end
  if window.fullscreen and window.fullscreen ~= 0 and window.fullscreen ~= false then
    return
  end

  -- Shrink the long side to the video's aspect, never grow the window.
  local w, h = window.size[1], window.size[2]
  if w / h > video.aspect then
    w = math.floor(h * video.aspect + 0.5)
  else
    h = math.floor(w / video.aspect + 0.5)
  end
  if w == window.size[1] and h == window.size[2] then
    return
  end

  run({
    "hyprctl",
    "dispatch",
    string.format('hl.dsp.window.resize({ window = "address:%s", x = %d, y = %d })', window.address, w, h),
  })
end

local function schedule()
  if pending then
    pending:kill()
  end
  pending = mp.add_timeout(0.3, fit)
end

mp.observe_property("osd-dimensions", "native", schedule)
mp.observe_property("video-params", "native", schedule)

mp.add_key_binding("c", "yt-tile-crop", function()
  local cropped = (mp.get_property_number("panscan") or 0) > 0
  mp.set_property_number("panscan", cropped and 0 or 1)
  mp.osd_message(cropped and "Fit video" or "Crop to fill", 1)
end)
