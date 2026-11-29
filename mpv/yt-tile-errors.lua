-- yt-tile-errors: when a link can't be played, say why in a notification
-- instead of the window just closing.

local mp = require("mp")

local last_error

mp.enable_messages("error")
mp.register_event("log-message", function(event)
  if event.level == "error" or event.level == "fatal" then
    last_error = event.text:gsub("%s+$", "")
  end
end)

mp.register_event("end-file", function(event)
  if event.reason ~= "error" then
    return
  end
  local reason = last_error or event.file_error or "unknown error"
  mp.command_native({
    name = "subprocess",
    args = { "notify-send", "-a", "Video tile", "-i", "video-x-generic", "Video tile", "Couldn't play this link: " .. reason },
    playback_only = false,
  })
end)
