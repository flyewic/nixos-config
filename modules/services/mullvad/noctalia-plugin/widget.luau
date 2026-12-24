--!nonstrict
-- Bar widget for Mullvad VPN: shows tunnel state and active exit location;
-- clicking toggles the Mullvad control panel.

local state = "disconnected"
local label = "VPN"
local glyph = "shield"
local tooltip = "Mullvad VPN (click to open controls)"

local function render()
  barWidget.setGlyph(glyph)
  barWidget.setText(label)
  barWidget.setTooltip(tooltip)
end

local function applyStatus(data: any)
  if type(data) ~= "table" or type(data.state) ~= "string" then
    state = "offline"
    glyph = "alert-circle"
    label = "VPN (off)"
    tooltip = "Mullvad daemon is not responding (click to open controls)"
    render()
    return
  end

  state = data.state
  local details = type(data.details) == "table" and data.details or {}
  local loc = type(details.location) == "table" and details.location or {}
  local city = type(loc.city) == "string" and loc.city or nil
  local country = type(loc.country) == "string" and loc.country or nil
  local hostname = type(loc.hostname) == "string" and loc.hostname or nil
  local ipv4 = type(loc.ipv4) == "string" and loc.ipv4 or nil
  local lockedDown = details.locked_down == true

  if state == "connected" then
    glyph = "shield-check"
    label = city or country or hostname or "VPN"
    local place = (city and country) and `{city}, {country}` or (city or country or "Connected")
    local extra = hostname and ` ({hostname})` or ""
    local ipPart = ipv4 and ` • {ipv4}` or ""
    tooltip = `Mullvad: Connected ({place}{extra}){ipPart}`
  elseif state == "connecting" then
    glyph = "shield"
    label = "Connecting…"
    tooltip = "Mullvad: Connecting to relay…"
  elseif state == "disconnecting" then
    glyph = "shield"
    label = "Disconnecting…"
    tooltip = "Mullvad: Disconnecting…"
  elseif state == "error" then
    glyph = "alert-circle"
    label = "VPN err"
    tooltip = "Mullvad: Blocked in error state (click to open controls)"
  else
    if lockedDown then
      glyph = "shield-lock"
      label = "Locked"
      tooltip = "Mullvad: Disconnected (lockdown mode active)"
    else
      glyph = "shield"
      label = "VPN off"
      tooltip = "Mullvad: Disconnected (click to open controls)"
    end
  end

  noctalia.state.set("mullvad.state", state)
  render()
end

local function pollStatus()
  noctalia.runAsync({ "mullvad", "status", "--json" }, function(res)
    if res.exitCode ~= 0 or res.timedOut or type(res.stdout) ~= "string" then
      applyStatus(nil)
      return
    end
    local data = noctalia.json.decode(res.stdout)
    applyStatus(data)
  end, 3000)
end

local function runAction(args: { string })
  noctalia.runAsync(args, function()
    pollStatus()
  end, 5000)
end

function update()
  noctalia.setUpdateInterval(5000)
  pollStatus()
end

function onClick()
  noctalia.togglePanel("mullvad/mullvad:panel")
end

function onIpc(event, _payload)
  if event == "panel" then
    noctalia.togglePanel("mullvad/mullvad:panel")
  elseif event == "connect" then
    runAction({ "mullvad", "connect" })
  elseif event == "disconnect" then
    runAction({ "mullvad", "disconnect" })
  elseif event == "reconnect" then
    runAction({ "mullvad", "reconnect" })
  elseif event == "toggle" then
    if state == "connected" or state == "connecting" then
      runAction({ "mullvad", "disconnect" })
    else
      runAction({ "mullvad", "connect" })
    end
  end
end

noctalia.state.watch("mullvad.refresh", function()
  pollStatus()
end)

render()
pollStatus()
