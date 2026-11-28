-- yt-tile-osc: minimal on-screen controls for the video tile, replacing
-- mpv's own. A large play/pause in the middle, a full-width seek bar, the
-- time, and mute. Everything scales with the window and fades out while the
-- video plays and the mouse is still.
--
-- Mouse: click the video to play/pause, click or drag the bar to seek,
-- click the speaker to mute.

local mp = require("mp")

local HIDE_AFTER = 1.6 -- seconds of a still mouse before the controls hide

local overlay = mp.create_osd_overlay("ass-events")
local mouse = { x = -1, y = -1, hover = false, moved_at = 0 }
local drag = nil -- fraction of the video under the pointer while dragging
local flash_until = 0
local layout = nil
local last_data = nil

-- Drawing helpers. Coordinates are OSD pixels; ASS wants integers.

local function n(v)
  return string.format("%d", math.floor(v + 0.5))
end

local function clamp(v, lo, hi)
  return math.max(lo, math.min(hi, v))
end

local function rect(x0, y0, x1, y1)
  return string.format("m %s %s l %s %s l %s %s l %s %s", n(x0), n(y0), n(x1), n(y0), n(x1), n(y1), n(x0), n(y1))
end

local function circle(cx, cy, r)
  local k = 0.5523 * r
  return string.format(
    "m %s %s b %s %s %s %s %s %s b %s %s %s %s %s %s b %s %s %s %s %s %s b %s %s %s %s %s %s",
    n(cx - r), n(cy),
    n(cx - r), n(cy - k), n(cx - k), n(cy - r), n(cx), n(cy - r),
    n(cx + k), n(cy - r), n(cx + r), n(cy - k), n(cx + r), n(cy),
    n(cx + r), n(cy + k), n(cx + k), n(cy + r), n(cx), n(cy + r),
    n(cx - k), n(cy + r), n(cx - r), n(cy + k), n(cx - r), n(cy)
  )
end

local function poly(points)
  local parts = { "m", n(points[1]), n(points[2]), "l" }
  for i = 3, #points do
    parts[#parts + 1] = n(points[i])
  end
  return table.concat(parts, " ")
end

-- A thick line from (x0, y0) to (x1, y1), as a quad.
local function stroke(x0, y0, x1, y1, width)
  local dx, dy = x1 - x0, y1 - y0
  local len = math.sqrt(dx * dx + dy * dy)
  local ox, oy = -dy / len * width / 2, dx / len * width / 2
  return poly({ x0 + ox, y0 + oy, x1 + ox, y1 + oy, x1 - ox, y1 - oy, x0 - ox, y0 - oy })
end

-- alpha is ASS alpha: "00" opaque, "FF" invisible.
local function shape(path, alpha, color)
  return string.format("{\\an7\\pos(0,0)\\bord0\\shad0\\1c&H%s&\\1a&H%s&\\p1}%s{\\p0}", color or "FFFFFF", alpha, path)
end

local function text(x, y, align, size, str, outline)
  return string.format(
    "{\\an%d\\pos(%s,%s)\\fs%s\\bord%s\\shad0\\1c&HFFFFFF&\\3c&H000000&\\1a&H00&\\3a&H40&}%s",
    align, n(x), n(y), n(size), n(outline or 0), str
  )
end

local function clock(t)
  t = math.max(0, math.floor(t or 0))
  local h, m, s = math.floor(t / 3600), math.floor(t % 3600 / 60), t % 60
  if h > 0 then
    return string.format("%d:%02d:%02d", h, m, s)
  end
  return string.format("%d:%02d", m, s)
end

local function inside(box)
  return box and mouse.hover and mouse.x >= box.x0 and mouse.x <= box.x1 and mouse.y >= box.y0 and mouse.y <= box.y1
end

-- Layout, recomputed from the window size on every render.

local function compute()
  local dims = mp.get_property_native("osd-dimensions")
  if not dims or dims.w == 0 or dims.h == 0 then
    return nil
  end
  local W, H = dims.w, dims.h
  local u = mp.get_property_number("display-hidpi-scale", 1) or 1
  local L = { W = W, H = H, u = u }

  L.bar_h = clamp(H * 0.16, 34 * u, 52 * u)
  L.bar_y = H - L.bar_h
  L.pad = 12 * u

  -- Seek track along the top of the strip; its hit area is generous.
  L.track_y = L.bar_y + L.bar_h * 0.3
  L.track_x0, L.track_x1 = L.pad, W - L.pad
  L.seek = { x0 = 0, y0 = L.bar_y - 4 * u, x1 = W, y1 = L.bar_y + L.bar_h * 0.52 }

  -- Row under the track: time on the left, mute on the right.
  L.row_y = L.bar_y + L.bar_h * 0.7
  L.font = L.bar_h * 0.34
  L.icon = L.bar_h * 0.4
  L.mute = {
    x0 = W - L.pad - L.icon * 1.2,
    y0 = L.row_y - L.icon * 0.75,
    x1 = W,
    y1 = H,
  }

  L.radius = clamp(math.min(W, L.bar_y) * 0.13, 16 * u, 40 * u)
  L.cx, L.cy = W / 2, H / 2
  L.center = { x0 = L.cx - L.radius, y0 = L.cy - L.radius, x1 = L.cx + L.radius, y1 = L.cy + L.radius }
  return L
end

local function seekable()
  local duration = mp.get_property_number("duration")
  return mp.get_property_bool("seekable") and duration and duration > 0, duration
end

local function fraction_at(x)
  local L = layout
  return clamp((x - L.track_x0) / (L.track_x1 - L.track_x0), 0, 1)
end

local function visible()
  if drag or mp.get_property_bool("pause") or mp.get_time() < flash_until then
    return true
  end
  return mouse.hover and mp.get_time() - mouse.moved_at < HIDE_AFTER
end

-- Drawing.

local function draw_speaker(L, out, hot)
  local s = L.icon
  local x, y = L.mute.x0 + (L.mute.x1 - L.pad - L.mute.x0 - s) / 2, L.row_y - s / 2
  local a = hot and "00" or "30"
  out[#out + 1] = shape(poly({
    x, y + s * 0.35, x + s * 0.25, y + s * 0.35, x + s * 0.55, y + s * 0.08,
    x + s * 0.55, y + s * 0.92, x + s * 0.25, y + s * 0.65, x, y + s * 0.65,
  }), a)
  if mp.get_property_bool("mute") then
    local w = math.max(2, s * 0.1)
    out[#out + 1] = shape(stroke(x + s * 0.68, y + s * 0.32, x + s * 1.0, y + s * 0.68, w), a)
    out[#out + 1] = shape(stroke(x + s * 0.68, y + s * 0.68, x + s * 1.0, y + s * 0.32, w), a)
  else
    out[#out + 1] = shape(rect(x + s * 0.66, y + s * 0.38, x + s * 0.76, y + s * 0.62), a)
    out[#out + 1] = shape(rect(x + s * 0.86, y + s * 0.24, x + s * 0.96, y + s * 0.76), a)
  end
end

local function draw_center(L, out, hot)
  local r = L.radius
  out[#out + 1] = shape(circle(L.cx, L.cy, r), hot and "50" or "78", "000000")
  local a = hot and "00" or "18"
  if mp.get_property_bool("pause") then
    out[#out + 1] = shape(poly({
      L.cx - r * 0.3, L.cy - r * 0.45, L.cx + r * 0.5, L.cy, L.cx - r * 0.3, L.cy + r * 0.45,
    }), a)
  else
    local bw, bh = r * 0.2, r * 0.45
    out[#out + 1] = shape(rect(L.cx - r * 0.36, L.cy - bh, L.cx - r * 0.36 + bw, L.cy + bh), a)
    out[#out + 1] = shape(rect(L.cx + r * 0.36 - bw, L.cy - bh, L.cx + r * 0.36, L.cy + bh), a)
  end
end

local function draw_seek(L, out, duration)
  local u = L.u
  local hot = drag ~= nil or inside(L.seek)
  local th = (hot and 5 or 3) * u
  local y0, y1 = L.track_y - th / 2, L.track_y + th / 2
  local x0, x1 = L.track_x0, L.track_x1
  local span = x1 - x0

  local position = mp.get_property_number("time-pos") or 0
  local played = drag or clamp(position / duration, 0, 1)
  local cached = clamp((mp.get_property_number("demuxer-cache-time") or 0) / duration, played, 1)

  out[#out + 1] = shape(rect(x0, y0, x1, y1), "B0")
  out[#out + 1] = shape(rect(x0, y0, x0 + span * cached, y1), "80")
  out[#out + 1] = shape(rect(x0, y0, x0 + span * played, y1), "00", "4040FF")
  if hot then
    out[#out + 1] = shape(circle(x0 + span * played, L.track_y, 6 * u), "00", "4040FF")
    -- Time under the pointer, above the bar.
    local f = drag or fraction_at(mouse.x)
    local tx = clamp(x0 + span * f, L.pad + L.font * 1.6, L.W - L.pad - L.font * 1.6)
    out[#out + 1] = text(tx, L.bar_y - 8 * u, 2, L.font, clock(f * duration), 2 * u)
  end

  local now = drag and drag * duration or position
  out[#out + 1] = text(L.pad, L.row_y, 4, L.font, clock(now) .. " / " .. clock(duration))
end

local function render()
  layout = compute()
  local data = ""
  if layout and visible() then
    local L = layout
    overlay.res_x, overlay.res_y = L.W, L.H
    local out = {}
    out[#out + 1] = shape(rect(0, L.bar_y, L.W, L.H), "70", "000000")
    local can_seek, duration = seekable()
    if can_seek then
      draw_seek(L, out, duration)
    else
      out[#out + 1] = text(L.pad, L.row_y, 4, L.font, "LIVE")
    end
    draw_speaker(L, out, inside(L.mute))
    draw_center(L, out, inside(L.center))
    data = table.concat(out, "\n")
  end
  if data ~= last_data then
    overlay.data = data
    overlay:update()
    last_data = data
  end
end

local function flash()
  flash_until = mp.get_time() + HIDE_AFTER
  render()
end

-- Input.

mp.observe_property("mouse-pos", "native", function(_, pos)
  if not pos then
    return
  end
  if pos.x ~= mouse.x or pos.y ~= mouse.y then
    mouse.moved_at = mp.get_time()
  end
  mouse.x, mouse.y, mouse.hover = pos.x, pos.y, pos.hover
  if drag and layout then
    drag = fraction_at(mouse.x)
  end
  render()
end)

mp.add_forced_key_binding("MBTN_LEFT", "yt-tile-click", function(event)
  local L = layout
  if not L then
    return
  end
  if event.event == "down" then
    local was_visible = visible()
    mouse.moved_at = mp.get_time()
    if not was_visible or mouse.y < L.seek.y0 then
      mp.command("cycle pause")
    elseif inside(L.mute) then
      mp.command("cycle mute")
    elseif inside(L.seek) and seekable() then
      drag = fraction_at(mouse.x)
    end
  elseif event.event == "up" and drag then
    mp.commandv("seek", tostring(drag * 100), "absolute-percent")
    drag = nil
  end
  render()
end, { complex = true })

-- No double-click fullscreen; Super+F does that, and fast seek-bar clicks
-- would trip it.
mp.add_forced_key_binding("MBTN_LEFT_DBL", "yt-tile-dblclick", function() end)

for _, property in ipairs({ "pause", "mute", "osd-dimensions", "duration" }) do
  mp.observe_property(property, "native", function()
    render()
  end)
end
mp.register_event("seek", flash)
mp.observe_property("pause", "bool", flash)

-- Keep the seek bar moving, and hide the controls once the mouse settles.
mp.add_periodic_timer(0.25, render)
