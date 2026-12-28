--!nonstrict
-- Interactive control panel for Screen Recorder: start/pause/resume/stop,
-- capture source picker, audio source picker, cursor toggle, and folder access.

local state = "idle"
local available = false
local elapsedSec = 0
local videoSource = "focused"
local audioSource = "default_output"
local showCursor = true
local outputDir = ""
local lastFile = ""
local closeButton = true

local VIDEO_VALUES = { "focused", "region", "portal" }
local VIDEO_LABELS = { "Focused Monitor", "Region (slurp)", "Portal" }

local AUDIO_VALUES = { "default_output", "default_input", "both", "none" }
local AUDIO_LABELS = { "System Audio", "Microphone", "System + Mic", "No Audio" }

local function formatDuration(sec: number): string
  local mins = math.floor(sec / 60)
  local rem = sec % 60
  return string.format("%02d:%02d", mins, rem)
end

local function indexOf(list: { string }, value: string): number
  for i, item in ipairs(list) do
    if item == value then
      return i - 1
    end
  end
  return 0
end

local function send(payload)
  payload.focusedOutputName = noctalia.focusedOutputName()
  payload.ts = os.clock()
  noctalia.state.set("command", payload)
end

local function section(title: string, control)
  return ui.column({ gap = 6 }, {
    ui.label({ text = title, fontWeight = "medium", color = "on_surface_variant" }),
    control,
  })
end

local function render()
  local header = {
    ui.label({
      text = "Screen Recorder",
      fontSize = 16,
      fontWeight = "bold",
      color = "on_surface",
      flexGrow = 1,
    }),
  }
  if closeButton then
    table.insert(header, ui.button({ glyph = "close", onClick = "onClose" }))
  end

  local statusText = "Ready"
  local statusColor = "on_surface_variant"
  if not available then
    statusText = "gpu-screen-recorder not found"
    statusColor = "error"
  elseif state == "recording" then
    statusText = `Recording • {formatDuration(elapsedSec)}`
    statusColor = "error"
  elseif state == "paused" then
    statusText = `Paused • {formatDuration(elapsedSec)}`
    statusColor = "secondary"
  elseif state == "picking" then
    statusText = "Select a region on screen…"
    statusColor = "primary"
  elseif state == "pending" then
    statusText = "Starting recorder…"
    statusColor = "primary"
  end

  local controls = {}
  if not available then
    table.insert(controls, ui.label({ text = "Install gpu-screen-recorder to record.", color = "on_surface_variant" }))
  elseif state == "idle" then
    table.insert(
      controls,
      ui.button({
        text = "Start Recording",
        glyph = "video",
        onClick = "onStart",
      })
    )
  elseif state == "recording" then
    table.insert(
      controls,
      ui.row({ gap = 8, align = "center" }, {
        ui.button({ text = "Pause", glyph = "player-pause", onClick = "onPauseToggle" }),
        ui.button({ text = "Stop", glyph = "player-stop", onClick = "onStop" }),
      })
    )
  elseif state == "paused" then
    table.insert(
      controls,
      ui.row({ gap = 8, align = "center" }, {
        ui.button({ text = "Resume", glyph = "player-play", onClick = "onPauseToggle" }),
        ui.button({ text = "Stop", glyph = "player-stop", onClick = "onStop" }),
      })
    )
  else
    table.insert(
      controls,
      ui.button({
        text = "Cancel",
        glyph = "close",
        onClick = "onStop",
      })
    )
  end

  local body = {
    ui.label({ text = statusText, fontWeight = "medium", color = statusColor }),
    ui.column({ gap = 8 }, controls),
  }

  if state == "idle" and available then
    table.insert(
      body,
      section(
        "Capture Source",
        ui.select({
          options = VIDEO_LABELS,
          selectedIndex = indexOf(VIDEO_VALUES, videoSource),
          onChange = "onVideoSourceChange",
        })
      )
    )

    table.insert(
      body,
      section(
        "Audio",
        ui.select({
          options = AUDIO_LABELS,
          selectedIndex = indexOf(AUDIO_VALUES, audioSource),
          onChange = "onAudioSourceChange",
        })
      )
    )

    table.insert(
      body,
      ui.button({
        text = showCursor and "Cursor: Shown" or "Cursor: Hidden",
        glyph = showCursor and "check" or "close",
        onClick = "onToggleCursor",
      })
    )
  end

  local footer = {
    ui.button({ text = "Recordings", glyph = "folder", onClick = "onOpenFolder" }),
  }
  if lastFile ~= "" then
    table.insert(footer, ui.button({ text = "Open Last", glyph = "player-play", onClick = "onOpenLast" }))
  end
  table.insert(body, ui.row({ gap = 8, align = "center" }, footer))

  panel.render(ui.column({ flexGrow = 1, gap = 14 }, {
    ui.row({ align = "center", justify = "space_between", gap = 8 }, header),
    ui.scroll({ flexGrow = 1, gap = 12 }, body),
  }))
end

local function applyStatus(status)
  if type(status) == "table" then
    state = status.state or "idle"
    available = status.available == true
    elapsedSec = tonumber(status.elapsedSec) or 0
    if type(status.videoSource) == "string" then
      videoSource = status.videoSource
    end
    if type(status.audioSource) == "string" then
      audioSource = status.audioSource
    end
    if type(status.showCursor) == "boolean" then
      showCursor = status.showCursor
    end
    if type(status.outputDir) == "string" then
      outputDir = status.outputDir
    end
    if type(status.lastFile) == "string" then
      lastFile = status.lastFile
    end
  end
  render()
end

function onOpen(_context)
  closeButton = noctalia.getSetting("shell.show_close_buttons") ~= false
  applyStatus(noctalia.state.get("status"))
end

function onClose()
  panel.close()
end

function onStart()
  if videoSource == "region" then
    panel.close()
  end
  send({ action = "start" })
end

function onStop()
  send({ action = "stop" })
end

function onPauseToggle()
  send({ action = "pause-toggle" })
end

function onVideoSourceChange(index, _text)
  local idx = (tonumber(index) or 0) + 1
  local val = VIDEO_VALUES[idx]
  if val then
    videoSource = val
    send({ action = "set-options", videoSource = videoSource })
    render()
  end
end

function onAudioSourceChange(index, _text)
  local idx = (tonumber(index) or 0) + 1
  local val = AUDIO_VALUES[idx]
  if val then
    audioSource = val
    send({ action = "set-options", audioSource = audioSource })
    render()
  end
end

function onToggleCursor()
  showCursor = not showCursor
  send({ action = "set-options", showCursor = showCursor })
  render()
end

function onOpenFolder()
  local dir = outputDir ~= "" and outputDir or noctalia.expandPath("~/Videos/Recordings")
  noctalia.openPath(dir)
  panel.close()
end

function onOpenLast()
  if lastFile ~= "" then
    noctalia.openPath(lastFile)
    panel.close()
  end
end

noctalia.state.watch("status", function()
  applyStatus(noctalia.state.get("status"))
end)
