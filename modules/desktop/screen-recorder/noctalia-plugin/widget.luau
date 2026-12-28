--!nonstrict
-- Bar widget for Screen Recorder: shows recording/paused status and live timer.
-- Left click toggles the control panel; right click starts/stops; middle click
-- pauses/resumes.

local state = "idle"
local available = false
local elapsedSec = 0

local function formatDuration(sec: number): string
  local mins = math.floor(sec / 60)
  local rem = sec % 60
  return string.format("%02d:%02d", mins, rem)
end

local function send(action: string)
  noctalia.state.set("command", {
    action = action,
    focusedOutputName = noctalia.focusedOutputName(),
    ts = os.clock(),
  })
end

local function applyStatus(status)
  if type(status) == "table" then
    state = status.state or "idle"
    available = status.available == true
    elapsedSec = tonumber(status.elapsedSec) or 0
  end

  if not available then
    barWidget.setGlyph("video-off")
    barWidget.setGlyphColor("on_surface_variant")
    barWidget.setText("")
    barWidget.setTooltip("Screen Recorder: gpu-screen-recorder not found")
    return
  end

  if state == "recording" then
    local timer = formatDuration(elapsedSec)
    barWidget.setGlyph("video")
    barWidget.setGlyphColor("error")
    barWidget.setColor("error")
    barWidget.setText(timer)
    barWidget.setTooltip(`Recording ({timer}) • Left: controls • Middle: pause • Right: stop`)
  elseif state == "paused" then
    local timer = formatDuration(elapsedSec)
    barWidget.setGlyph("player-pause")
    barWidget.setGlyphColor("secondary")
    barWidget.setColor("secondary")
    barWidget.setText(`{timer} (paused)`)
    barWidget.setTooltip(`Paused ({timer}) • Left: controls • Middle: resume • Right: stop`)
  elseif state == "picking" then
    barWidget.setGlyph("crop")
    barWidget.setGlyphColor("primary")
    barWidget.setColor("primary")
    barWidget.setText("Pick…")
    barWidget.setTooltip("Select a screen region to record (Right-click to cancel)")
  elseif state == "pending" then
    barWidget.setGlyph("video")
    barWidget.setGlyphColor("primary")
    barWidget.setColor("primary")
    barWidget.setText("Starting…")
    barWidget.setTooltip("Starting screen recording…")
  else
    barWidget.setGlyph("video")
    barWidget.setGlyphColor("on_surface")
    barWidget.setText("")
    barWidget.setTooltip("Screen Recorder • Left: controls • Right: start recording")
  end
end

function onClick()
  noctalia.togglePanel("screen-recorder/screen-recorder:panel")
end

function onRightClick()
  if not available then
    return
  end
  if state == "idle" then
    send("start")
  else
    send("stop")
  end
end

function onMiddleClick()
  if not available then
    return
  end
  if state == "recording" or state == "paused" then
    send("pause-toggle")
  end
end

applyStatus(noctalia.state.get("status"))
noctalia.state.watch("status", function()
  applyStatus(noctalia.state.get("status"))
end)
