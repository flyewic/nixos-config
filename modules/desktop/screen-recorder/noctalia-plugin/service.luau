--!nonstrict
-- Headless service for gpu-screen-recorder: owns recording lifecycle,
-- pause/resume (SIGUSR2), elapsed timer, and shared plugin state.

local state = "idle" -- idle | picking | pending | recording | paused
local available = false
local checkedAvailability = false
local elapsedSec = 0
local pendingTicks = 0
local processCheckPending = false
local stateGeneration = 0

local outputPath = ""
local lastFile = ""

-- Active capture options (seeded from plugin settings, editable live from panel).
local videoSource = "focused"
local audioSource = "default_output"
local showCursor = true

local PENDING_TIMEOUT_TICKS = 15

local function shellQuote(s: string): string
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function trim(s: string): string
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function outputDirectory(): string
  local configured = noctalia.getConfig("directory")
  local raw = (type(configured) == "string" and configured ~= "") and configured or "~/Videos/Recordings"
  local dir = noctalia.expandPath(raw)
  if dir:sub(-1) ~= "/" then
    dir = dir .. "/"
  end
  return dir
end

local function stateDirPath(): string
  local stateHome = noctalia.getenv("XDG_STATE_HOME")
  local base = (type(stateHome) == "string" and stateHome ~= "")
    and stateHome
    or noctalia.expandPath("~/.local/state")
  return base .. "/noctalia"
end

local function logFilePath(): string
  return stateDirPath() .. "/screen-recorder.log"
end

local function pidFilePath(): string
  return stateDirPath() .. "/screen-recorder.pid"
end

-- Anchor on argv[0] so Linux's 15-char /proc/pid/comm truncation never misses
-- "gpu-screen-recorder" and sh/pgrep shells never match themselves.
local GSR_ARGV_PATTERN = "^([^ ]*/)?gpu-screen-recorder -w "

local function loadDefaults()
  local vs = noctalia.getConfig("video_source")
  if vs == "focused" or vs == "region" or vs == "portal" then
    videoSource = vs
  end
  local as = noctalia.getConfig("audio_source")
  if as == "default_output" or as == "default_input" or as == "both" or as == "none" then
    audioSource = as
  end
  local sc = noctalia.getConfig("show_cursor")
  if type(sc) == "boolean" then
    showCursor = sc
  end
end

local function publishStatus()
  noctalia.state.set("status", {
    state = state,
    available = available,
    elapsedSec = elapsedSec,
    videoSource = videoSource,
    audioSource = audioSource,
    showCursor = showCursor,
    outputDir = outputDirectory(),
    lastFile = lastFile,
  })
end

local function setState(nextState: string)
  if state ~= nextState then
    stateGeneration += 1
    state = nextState
    if nextState == "idle" then
      elapsedSec = 0
      pendingTicks = 0
    elseif nextState == "pending" then
      elapsedSec = 0
      pendingTicks = 0
    end
  end
  publishStatus()
end

local function signalRecorder(sig: string, forceKillAfter: boolean)
  local pidFile = shellQuote(pidFilePath())
  local pattern = shellQuote(GSR_ARGV_PATTERN)
  local findPids = `pids=""; if [ -f {pidFile} ]; then p=$(cat {pidFile} 2>/dev/null); if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then pids="$p"; fi; fi; if [ -z "$pids" ]; then pids=$(pgrep -f -- {pattern} 2>/dev/null || true); fi`
  local cmd = `{findPids}; [ -n "$pids" ] || exit 0; kill -s {sig} $pids 2>/dev/null || true`
  if forceKillAfter then
    cmd = cmd
      .. `; for _ in 1 2 3 4 5 6 7 8 9 10; do alive=0; for p in $pids; do kill -0 "$p" 2>/dev/null && alive=1; done; [ "$alive" -eq 0 ] && break; sleep 0.5; done; kill -s KILL $pids 2>/dev/null || true; rm -f {pidFile}`
  end
  noctalia.runAsync({ "sh", "-c", cmd })
end

local function checkSavedFile(savedPath: string, notifyIfMissing: boolean)
  if savedPath == "" then
    return
  end
  noctalia.runAsync({ "sh", "-c", `sleep 0.6; test -s {shellQuote(savedPath)}` }, function(res)
    if res.exitCode == 0 then
      lastFile = savedPath
      publishStatus()
      noctalia.notify("Recording Saved", savedPath, {
        actions = {
          { id = "open", label = "Open" },
          { id = "reveal", label = "Show in folder" },
        },
        onAction = "onRecordingSavedAction",
        context = savedPath,
      })
    elseif notifyIfMissing then
      noctalia.notifyError("Screen Recorder", "Recording stopped without saving a file. Check ~/.local/state/noctalia/screen-recorder.log")
    end
  end, 5000)
end

local function buildAudioFlags(): string
  if audioSource == "none" then
    return ""
  elseif audioSource == "both" then
    return '-ac opus -a "default_output|default_input"'
  else
    return `-ac opus -a {shellQuote(audioSource)}`
  end
end

local function launchRecorder(target: string, regionGeo: string?)
  local dir = outputDirectory()
  local filename = `recording_{noctalia.formatTime("%Y%m%d_%H%M%S")}.mp4`
  outputPath = dir .. filename

  local fps = tonumber(noctalia.getConfig("frame_rate")) or 60
  local codec = noctalia.getConfig("video_codec")
  if codec ~= "h264" and codec ~= "hevc" and codec ~= "av1" then
    codec = "h264"
  end

  local cursorFlag = showCursor and "yes" or "no"
  local audioFlags = buildAudioFlags()
  local regionFlag = (target == "region" and regionGeo and regionGeo ~= "")
    and `-region {shellQuote(regionGeo)}`
    or ""

  local stateDir = stateDirPath()
  local logFile = logFilePath()
  local pidFile = pidFilePath()
  local cmd = table.concat({
    `mkdir -p {shellQuote(dir)} {shellQuote(stateDir)}`,
    `printf '=== gpu-screen-recorder %s ===\n' "$(date '+%Y-%m-%d %H:%M:%S')" > {shellQuote(logFile)}`,
    `printf '%s\n' "$$" > {shellQuote(pidFile)}`,
    `exec gpu-screen-recorder -w {shellQuote(target)} {regionFlag} -fm vfr -f {fps} -k {codec} -q very_high {audioFlags} -cursor {cursorFlag} -v no -o {shellQuote(outputPath)} >> {shellQuote(logFile)} 2>&1`,
  }, " && ")

  setState("pending")
  noctalia.runAsync({ "sh", "-c", cmd })
end

local function startRecording(focusedOutputName: string?, sourceOverride: string?)
  if not available or state ~= "idle" then
    return
  end

  local mode = (sourceOverride == "focused" or sourceOverride == "region" or sourceOverride == "portal")
    and sourceOverride
    or videoSource

  if mode == "region" then
    if not noctalia.commandExists("slurp") then
      noctalia.notifyError("Screen Recorder", "slurp is required for region recording.")
      return
    end
    setState("picking")
    noctalia.runAsync({ "slurp", "-f", "%wx%h+%x+%y" }, function(res)
      if state ~= "picking" then
        return
      end
      local geo = trim(res.stdout or "")
      if res.exitCode ~= 0 or not geo:match("^%d+x%d+%+%-?%d+%+%-?%d+$") then
        setState("idle")
        return
      end
      launchRecorder("region", geo)
    end, 60000)
    return
  end

  if mode == "portal" then
    launchRecorder("portal", nil)
    return
  end

  local target = (type(focusedOutputName) == "string" and focusedOutputName ~= "")
    and focusedOutputName
    or "screen"
  launchRecorder(target, nil)
end

local function stopRecording()
  if state == "idle" then
    return
  end
  if state == "picking" then
    noctalia.runAsync({ "pkill", "-INT", "-x", "slurp" })
    setState("idle")
    return
  end
  local savedPath = outputPath
  outputPath = ""
  signalRecorder("INT", true)
  setState("idle")
  checkSavedFile(savedPath, true)
end

local function togglePause()
  if state == "recording" then
    signalRecorder("USR2", false)
    setState("paused")
  elseif state == "paused" then
    signalRecorder("USR2", false)
    setState("recording")
  end
end

local function checkProcessRunning()
  if processCheckPending then
    return
  end
  processCheckPending = true
  local gen = stateGeneration
  local pidFile = shellQuote(pidFilePath())
  local pattern = shellQuote(GSR_ARGV_PATTERN)
  local checkCmd = `if [ -f {pidFile} ]; then p=$(cat {pidFile} 2>/dev/null); [ -n "$p" ] && kill -0 "$p" 2>/dev/null && exit 0; fi; pgrep -f -- {pattern} >/dev/null 2>&1`
  noctalia.runAsync({ "sh", "-c", checkCmd }, function(res)
    processCheckPending = false
    if gen ~= stateGeneration then
      return
    end
    local running = (res.exitCode == 0)
    if state == "pending" then
      if running then
        setState("recording")
      else
        pendingTicks += 1
        if pendingTicks >= PENDING_TIMEOUT_TICKS then
          local savedPath = outputPath
          outputPath = ""
          setState("idle")
          checkSavedFile(savedPath, videoSource ~= "portal")
        end
      end
    elseif state == "recording" or state == "paused" then
      if not running then
        local savedPath = outputPath
        outputPath = ""
        setState("idle")
        checkSavedFile(savedPath, true)
      end
    elseif state == "idle" and running then
      setState("recording")
    end
  end, 1000)
end

local function handleCommand(cmd)
  if type(cmd) ~= "table" or type(cmd.action) ~= "string" then
    return
  end
  local action = cmd.action
  if action == "start" then
    startRecording(cmd.focusedOutputName, cmd.source)
  elseif action == "stop" then
    stopRecording()
  elseif action == "toggle" then
    if state == "idle" then
      startRecording(cmd.focusedOutputName, cmd.source)
    else
      stopRecording()
    end
  elseif action == "pause-toggle" then
    togglePause()
  elseif action == "pause" then
    if state == "recording" then
      togglePause()
    end
  elseif action == "resume" then
    if state == "paused" then
      togglePause()
    end
  elseif action == "set-options" then
    if cmd.videoSource == "focused" or cmd.videoSource == "region" or cmd.videoSource == "portal" then
      videoSource = cmd.videoSource
    end
    if cmd.audioSource == "default_output" or cmd.audioSource == "default_input" or cmd.audioSource == "both" or cmd.audioSource == "none" then
      audioSource = cmd.audioSource
    end
    if type(cmd.showCursor) == "boolean" then
      showCursor = cmd.showCursor
    end
    publishStatus()
  end
end

function update()
  noctalia.setUpdateInterval(1000)

  if not checkedAvailability then
    checkedAvailability = true
    loadDefaults()
    available = noctalia.commandExists("gpu-screen-recorder")
    publishStatus()
  end

  if state == "recording" then
    elapsedSec += 1
    publishStatus()
  end

  if state ~= "picking" then
    checkProcessRunning()
  end
end

function onIpc(event, payload)
  local focused = noctalia.focusedOutputName()
  local sourceOverride = (type(payload) == "string" and payload ~= "") and payload or nil
  handleCommand({
    action = event,
    focusedOutputName = focused,
    source = sourceOverride,
  })
end

function onConfigChanged()
  if state == "idle" then
    loadDefaults()
    publishStatus()
  end
end

function onExit()
  if state == "recording" or state == "paused" or state == "pending" then
    signalRecorder("INT", true)
  end
end

function onRecordingSavedAction(actionId, path)
  if type(path) ~= "string" or path == "" then
    return
  end
  if actionId == "open" then
    noctalia.openPath(path)
  elseif actionId == "reveal" then
    noctalia.revealPath(path)
  end
end

noctalia.state.watch("command", function()
  local cmd = noctalia.state.get("command")
  if type(cmd) == "table" then
    handleCommand(cmd)
  end
end)

loadDefaults()
available = noctalia.commandExists("gpu-screen-recorder")
checkedAvailability = true
publishStatus()
