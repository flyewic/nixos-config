--!nonstrict
-- Bar widget for kanshi: shows active output profile without hiding on
-- transient poll failures. With exactly 2 profiles, clicking toggles directly;
-- otherwise clicking opens the profile picker panel.

local activeProfile = ""
local profiles: { string } = {}
local switching = false

local function configPath(): string
  local configHome = noctalia.getenv("XDG_CONFIG_HOME")
  if not configHome or configHome == "" then
    return noctalia.expandPath("~/.config/kanshi/config")
  end
  return configHome .. "/kanshi/config"
end

local function render()
  local label = activeProfile ~= "" and activeProfile or "Display"
  barWidget.setGlyph("monitor")
  barWidget.setText(label)
  if #profiles == 2 then
    local other = (activeProfile == profiles[1]) and profiles[2] or profiles[1]
    barWidget.setTooltip(`Kanshi: {label} (click to switch to {other})`)
  else
    barWidget.setTooltip(`Kanshi: {label} (click to select profile)`)
  end
end

local function loadProfiles()
  noctalia.readFileAsync(configPath(), function(contents)
    if type(contents) ~= "string" then
      return
    end
    local found: { string } = {}
    for line in contents:gmatch("[^\r\n]+") do
      local name = line:match('^%s*profile%s+"([^"]*)"%s*{')
        or line:match("^%s*profile%s+([^%s{]+)%s*{")
      if name and name ~= "" then
        table.insert(found, name)
      end
    end
    if #found > 0 then
      profiles = found
      noctalia.state.set("kanshi.profiles", profiles)
      render()
    end
  end)
end

local function pollStatus()
  noctalia.runAsync({ "kanshictl", "status" }, function(res)
    if res.exitCode ~= 0 or res.timedOut or type(res.stdout) ~= "string" then
      -- Keep last known profile visible on transient failures.
      return
    end
    local current = res.stdout:match("^Current profile:%s*([^\r\n]+)")
    if current and current ~= "" and current ~= "(none)" then
      activeProfile = current
      noctalia.state.set("kanshi.active", activeProfile)
      render()
    end
  end, 2000)
end

local function switchTo(target: string)
  if switching or target == "" then
    return
  end
  switching = true
  activeProfile = target
  noctalia.state.set("kanshi.active", activeProfile)
  render()
  noctalia.runAsync({ "kanshictl", "switch", target }, function(res)
    switching = false
    if res.exitCode ~= 0 then
      noctalia.notifyError("Kanshi", `Failed to switch to {target}`)
    end
    pollStatus()
  end, 3000)
end

function update()
  noctalia.setUpdateInterval(5000)
  loadProfiles()
  pollStatus()
end

function onClick()
  if #profiles == 2 then
    local nextProfile = (activeProfile == profiles[1]) and profiles[2] or profiles[1]
    switchTo(nextProfile)
  else
    noctalia.togglePanel("kanshi/kanshi:panel")
  end
end

function onIpc(event, payload)
  if event == "toggle" and #profiles == 2 then
    local nextProfile = (activeProfile == profiles[1]) and profiles[2] or profiles[1]
    switchTo(nextProfile)
  elseif event == "switch" and payload and payload ~= "" then
    switchTo(payload)
  elseif event == "panel" then
    noctalia.togglePanel("kanshi/kanshi:panel")
  end
end

noctalia.state.watch("kanshi.active", function()
  local val = noctalia.state.get("kanshi.active")
  if type(val) == "string" and val ~= "" then
    activeProfile = val
    render()
  end
end)

render()
loadProfiles()
pollStatus()
