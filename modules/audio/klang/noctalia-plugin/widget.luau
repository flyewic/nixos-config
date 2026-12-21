--!nonstrict
-- Bar widget for klangd: shows active profile and daemon health; clicking
-- toggles the Klang control panel.

local label = "Klang"
local tooltip = "Klang PipeWire DSP (click to open controls)"
local online = false

local function render()
  barWidget.setGlyph(online and "volume-2" or "volume-x")
  barWidget.setText(label)
  barWidget.setTooltip(tooltip)
end

local function pollStatus()
  noctalia.runAsync({ "klang", "--json", "status" }, function(res)
    if res.exitCode ~= 0 or not res.stdout then
      online = false
      label = "Klang (off)"
      tooltip = "klangd is not responding (click to open controls)"
      render()
      return
    end

    local data = noctalia.json.decode(res.stdout)
    if type(data) == "table" then
      online = true
      local profile = data.active_profile or data.profile or "default"
      local rate = data.sample_rate or data.rate
      local quantum = data.quantum
      local xruns = data.xruns or 0
      label = tostring(profile)
      if rate and quantum then
        tooltip = `klangd: {profile} ({rate}Hz / {quantum}, xruns: {xruns})`
      else
        tooltip = `klangd: {profile} (xruns: {xruns})`
      end
    else
      online = true
      label = "Klang"
      tooltip = "klangd running"
    end
    render()
  end, 2000)
end

function update()
  noctalia.setUpdateInterval(5000)
  pollStatus()
end

function onClick()
  noctalia.togglePanel("klang/klang:panel")
end

function onIpc(event, payload)
  if event == "toggle" then
    noctalia.togglePanel("klang/klang:panel")
  elseif event == "profile" and payload and payload ~= "" then
    noctalia.runAsync({ "klang", "profile", "load", payload }, function()
      pollStatus()
    end, 3000)
  elseif event == "mute" and payload and payload ~= "" then
    noctalia.runAsync({ "klang", "mute", payload, "toggle" }, function()
      pollStatus()
    end, 3000)
  end
end
