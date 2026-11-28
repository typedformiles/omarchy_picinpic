-- yt-tile-fit: keep the video filling its window without black bars where
-- that can be done well.
--
-- Floating: the window snaps to the video's shape, so there are no bars.
-- Tiled: the layout owns the window's shape. `c` toggles crop mode, which
-- zooms the video to fill the tile but never cuts away more than MAX_CROP of
-- the picture, so a tall or narrow tile still shows most of the video. Crop
-- mode is re-applied whenever the window changes shape.

local mp = require("mp")
local utils = require("mp.utils")

local MAX_CROP = 0.2 -- most of the picture crop mode may cut away

local crop = false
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

-- panscan zooms linearly from fit (0) to fill (1). Filling a window whose
-- shape is a fraction r of the video's keeps r of the picture, so cap the
-- zoom where the kept share reaches 1 - MAX_CROP.
local function crop_amount(window_aspect, video_aspect)
  local r = math.min(window_aspect, video_aspect) / math.max(window_aspect, video_aspect)
  local keep = 1 - MAX_CROP
  if r >= keep then
    return 1
  end
  return (1 / keep - 1) * r / (1 - r)
end

local function fit()
  pending = nil

  local dims = mp.get_property_native("osd-dimensions")
  local video = mp.get_property_native("video-params")
  if not (dims and video and video.aspect and dims.w > 0 and dims.h > 0) then
    return
  end
  if mp.get_property_bool("fullscreen") then
    return
  end

  local window_aspect = dims.w / dims.h
  local panscan = crop and crop_amount(window_aspect, video.aspect) or 0
  if math.abs((mp.get_property_number("panscan") or 0) - panscan) > 0.001 then
    mp.set_property_number("panscan", panscan)
  end

  -- Already the video's shape: nothing for Hyprland to do.
  if math.abs(window_aspect - video.aspect) / video.aspect < 0.005 then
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
  crop = not crop
  mp.osd_message(crop and "Crop to fill" or "Fit video", 1)
  fit()
end)
