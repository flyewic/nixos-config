--!nonstrict
-- Interactive Noctalia panel for Mullvad VPN: connection controls, relay
-- location selector, daemon settings, and Mullvad GUI launcher.

type CityEntry = {
  name: string,
  code: string,
}

type CountryEntry = {
  name: string,
  code: string,
  cities: { CityEntry },
}

local vpnState = "disconnected"
local statusLine = "Checking Mullvad…"
local detailLine = ""
local lockedDown = false
local busy = false
local closeButton = true

local countries: { CountryEntry } = {}
local selectedCountryIndex = 0 -- 0 = Any, 1..#countries = countries[idx]
local selectedCityIndex = 0 -- 0 = Any city, 1..#cities = cities[idx]
local constraintCountry = "any"
local constraintCity = ""

local autoConnect = false
local lockdownMode = false
local allowLan = false

local function section(title: string, control: any)
  return ui.column({ gap = 8 }, {
    ui.label({ text = title, fontWeight = "medium", color = "on_surface_variant" }),
    control,
  })
end

local function notifyWidgetRefresh()
  noctalia.state.set("mullvad.refresh", tostring(os.time()) .. "-" .. tostring(math.random(1000, 9999)))
end

local function refreshAll() end

local function countryOptions(): { string }
  local opts: { string } = { "Any country" }
  for _, c in ipairs(countries) do
    table.insert(opts, `{c.name} ({c.code})`)
  end
  return opts
end

local function currentCountry(): CountryEntry?
  if selectedCountryIndex >= 1 and selectedCountryIndex <= #countries then
    return countries[selectedCountryIndex]
  end
  return nil
end

local function cityOptions(): { string }
  local opts: { string } = { "Any city" }
  local c = currentCountry()
  if c then
    for _, city in ipairs(c.cities) do
      table.insert(opts, `{city.name} ({city.code})`)
    end
  end
  return opts
end

local function syncSelectionIndices()
  selectedCountryIndex = 0
  selectedCityIndex = 0
  if constraintCountry == "" or constraintCountry == "any" then
    return
  end
  for i, c in ipairs(countries) do
    if c.code == constraintCountry then
      selectedCountryIndex = i
      if constraintCity ~= "" then
        for j, city in ipairs(c.cities) do
          if city.code == constraintCity then
            selectedCityIndex = j
            break
          end
        end
      end
      break
    end
  end
end

local function render()
  local header = {
    ui.label({
      text = "Mullvad VPN",
      fontSize = 16,
      fontWeight = "bold",
      color = "on_surface",
      flexGrow = 1,
    }),
    ui.button({ glyph = "refresh", onClick = "onRefresh" }),
  }
  if closeButton then
    table.insert(header, ui.button({ glyph = "close", onClick = "onClose" }))
  end

  local isConnected = (vpnState == "connected")
  local isActive = (vpnState == "connected" or vpnState == "connecting")

  local statusItems = {
    ui.label({ text = statusLine, color = "on_surface" }),
  }
  if detailLine ~= "" then
    table.insert(statusItems, ui.label({ text = detailLine, color = "on_surface_variant" }))
  elseif not isConnected and lockedDown then
    table.insert(
      statusItems,
      ui.label({ text = "Traffic blocked (lockdown mode)", color = "on_surface_variant" })
    )
  end

  local actionButtons = {
    ui.button({
      text = isActive and "Disconnect" or "Connect",
      glyph = isActive and "plug-off" or "plug-connected",
      onClick = "onToggleConnection",
    }),
  }
  if isActive then
    table.insert(
      actionButtons,
      ui.button({
        text = "Reconnect",
        glyph = "refresh",
        onClick = "onReconnect",
      })
    )
  end
  table.insert(statusItems, ui.row({ gap = 8, align = "center" }, actionButtons))

  local body = {
    section("Connection", ui.column({ gap = 8 }, statusItems)),
  }

  if #countries > 0 then
    local locationControls = {
      ui.select({
        options = countryOptions(),
        selectedIndex = selectedCountryIndex,
        onChange = "onCountrySelect",
      }),
    }
    local c = currentCountry()
    if c and #c.cities > 0 then
      table.insert(
        locationControls,
        ui.select({
          options = cityOptions(),
          selectedIndex = selectedCityIndex,
          onChange = "onCitySelect",
        })
      )
    end
    table.insert(body, section("Relay Location", ui.column({ gap = 8 }, locationControls)))
  end

  local settingsRows = {
    ui.row({ align = "center", justify = "space_between", gap = 8 }, {
      ui.label({ text = "Auto-connect", color = "on_surface", flexGrow = 1 }),
      ui.button({
        text = autoConnect and "On" or "Off",
        glyph = autoConnect and "check" or "close",
        onClick = "onToggleAutoConnect",
      }),
    }),
    ui.row({ align = "center", justify = "space_between", gap = 8 }, {
      ui.label({ text = "Lockdown mode", color = "on_surface", flexGrow = 1 }),
      ui.button({
        text = lockdownMode and "On" or "Off",
        glyph = lockdownMode and "shield-lock" or "shield",
        onClick = "onToggleLockdown",
      }),
    }),
    ui.row({ align = "center", justify = "space_between", gap = 8 }, {
      ui.label({ text = "Local network sharing", color = "on_surface", flexGrow = 1 }),
      ui.button({
        text = allowLan and "Allow" or "Block",
        glyph = allowLan and "check" or "close",
        onClick = "onToggleLan",
      }),
    }),
  }
  table.insert(body, section("Settings", ui.column({ gap = 8 }, settingsRows)))

  table.insert(
    body,
    ui.row({ gap = 8, align = "center" }, {
      ui.button({ text = "Open Mullvad", glyph = "external-link", onClick = "onOpenGui" }),
    })
  )

  panel.render(ui.column({ flexGrow = 1, gap = 14 }, {
    ui.row({ align = "center", justify = "space_between", gap = 8 }, header),
    ui.scroll({ flexGrow = 1, gap = 14 }, body),
  }))
end

local function fetchStatus()
  noctalia.runAsync({ "mullvad", "status", "--json" }, function(res)
    if res.exitCode ~= 0 or res.timedOut or type(res.stdout) ~= "string" then
      vpnState = "offline"
      statusLine = "Mullvad daemon offline"
      detailLine = ""
      render()
      return
    end

    local data = noctalia.json.decode(res.stdout)
    if type(data) ~= "table" or type(data.state) ~= "string" then
      vpnState = "offline"
      statusLine = "Unable to parse Mullvad status"
      detailLine = ""
      render()
      return
    end

    vpnState = data.state
    local details = type(data.details) == "table" and data.details or {}
    local loc = type(details.location) == "table" and details.location or {}
    local city = type(loc.city) == "string" and loc.city or nil
    local country = type(loc.country) == "string" and loc.country or nil
    local hostname = type(loc.hostname) == "string" and loc.hostname or nil
    local ipv4 = type(loc.ipv4) == "string" and loc.ipv4 or nil
    local entryHost = type(loc.entry_hostname) == "string" and loc.entry_hostname or nil
    lockedDown = details.locked_down == true

    if vpnState == "connected" then
      local place = (city and country) and `{city}, {country}` or (city or country or "Connected")
      statusLine = `Connected • {place}`
      local parts: { string } = {}
      if hostname then
        table.insert(parts, hostname)
      end
      if entryHost then
        table.insert(parts, `via {entryHost}`)
      end
      if ipv4 then
        table.insert(parts, ipv4)
      end
      detailLine = table.concat(parts, " • ")
    elseif vpnState == "connecting" then
      statusLine = "Connecting…"
      detailLine = hostname or ""
    elseif vpnState == "disconnecting" then
      statusLine = "Disconnecting…"
      detailLine = ""
    elseif vpnState == "error" then
      statusLine = "Error (traffic blocked)"
      detailLine = ""
    else
      statusLine = lockedDown and "Disconnected (locked down)" or "Disconnected"
      local place = (city and country) and `{city}, {country}` or (city or country or "")
      if place ~= "" and ipv4 then
        detailLine = `{place} • {ipv4}`
      else
        detailLine = ipv4 or place
      end
    end

    render()
  end, 3000)
end

local function fetchRelayConstraint()
  noctalia.runAsync({ "mullvad", "relay", "get" }, function(res)
    if res.exitCode ~= 0 or type(res.stdout) ~= "string" then
      return
    end
    local locLine = res.stdout:match("Location:%s*([^\r\n]+)")
    if locLine then
      if locLine:match("^any") then
        constraintCountry = "any"
        constraintCity = ""
      else
        local cc, ccc = locLine:match("country%s+([a-z][a-z])%s+city%s+([a-z]+)")
        if cc then
          constraintCountry = cc
          constraintCity = ccc or ""
        else
          local onlyCountry = locLine:match("country%s+([a-z][a-z])")
          if onlyCountry then
            constraintCountry = onlyCountry
            constraintCity = ""
          else
            local hostCountry, hostCity = locLine:match("([a-z][a-z])%-([a-z]+)%-")
            if hostCountry then
              constraintCountry = hostCountry
              constraintCity = hostCity or ""
            end
          end
        end
      end
      syncSelectionIndices()
      render()
    end
  end, 3000)
end

local function fetchRelays()
  if #countries > 0 then
    syncSelectionIndices()
    return
  end
  noctalia.runAsync({ "mullvad", "relay", "list" }, function(res)
    if res.exitCode ~= 0 or type(res.stdout) ~= "string" then
      return
    end
    local parsed: { CountryEntry } = {}
    local activeCountry: CountryEntry? = nil
    for line in res.stdout:gmatch("[^\r\n]+") do
      local cName, cCode = line:match("^([^%s\t][^%(]-)%s+%(([a-z][a-z])%)%s*$")
      if cName and cCode then
        activeCountry = { name = cName, code = cCode, cities = {} }
        table.insert(parsed, activeCountry)
      elseif activeCountry then
        local cityName, cityCode = line:match("^\t([^\t%(]-)%s+%(([a-z]+)%)%s*@")
        if cityName and cityCode then
          table.insert(activeCountry.cities, { name = cityName, code = cityCode })
        end
      end
    end
    countries = parsed
    syncSelectionIndices()
    render()
  end, 5000)
end

local function fetchSettings()
  noctalia.runAsync({ "mullvad", "auto-connect", "get" }, function(res)
    if res.exitCode == 0 and type(res.stdout) == "string" then
      autoConnect = res.stdout:lower():match(":%s*on%s*$") ~= nil
      render()
    end
  end, 3000)

  noctalia.runAsync({ "mullvad", "lockdown-mode", "get" }, function(res)
    if res.exitCode == 0 and type(res.stdout) == "string" then
      lockdownMode = res.stdout:lower():match(":%s*on%s*$") ~= nil
      render()
    end
  end, 3000)

  noctalia.runAsync({ "mullvad", "lan", "get" }, function(res)
    if res.exitCode == 0 and type(res.stdout) == "string" then
      allowLan = res.stdout:lower():match(":%s*allow%s*$") ~= nil
      render()
    end
  end, 3000)
end

refreshAll = function()
  fetchStatus()
  fetchRelayConstraint()
  fetchRelays()
  fetchSettings()
end

function onOpen(_context)
  closeButton = noctalia.getSetting("shell.show_close_buttons") ~= false
  render()
  refreshAll()
end

function onRefresh()
  refreshAll()
  notifyWidgetRefresh()
end

function onClose()
  panel.close()
end

function onToggleConnection()
  if busy then
    return
  end
  busy = true
  local disconnecting = (vpnState == "connected" or vpnState == "connecting")
  local cmd = disconnecting and "disconnect" or "connect"
  statusLine = disconnecting and "Disconnecting…" or "Connecting…"
  render()
  noctalia.runAsync({ "mullvad", cmd }, function(res)
    busy = false
    if res.exitCode ~= 0 then
      noctalia.notifyError("Mullvad VPN", `Failed to {cmd}`)
    end
    fetchStatus()
    notifyWidgetRefresh()
  end, 5000)
end

function onReconnect()
  if busy then
    return
  end
  busy = true
  statusLine = "Reconnecting…"
  render()
  noctalia.runAsync({ "mullvad", "reconnect" }, function(res)
    busy = false
    if res.exitCode ~= 0 then
      noctalia.notifyError("Mullvad VPN", "Failed to reconnect")
    end
    fetchStatus()
    notifyWidgetRefresh()
  end, 5000)
end

function onCountrySelect(index, _text)
  selectedCountryIndex = tonumber(index) or 0
  selectedCityIndex = 0
  local c = currentCountry()
  local args: { string }
  if c then
    constraintCountry = c.code
    constraintCity = ""
    args = { "mullvad", "relay", "set", "location", c.code }
  else
    constraintCountry = "any"
    constraintCity = ""
    args = { "mullvad", "relay", "set", "location", "any" }
  end
  render()
  noctalia.runAsync(args, function(res)
    if res.exitCode ~= 0 then
      noctalia.notifyError("Mullvad VPN", "Failed to update relay location")
    end
    fetchStatus()
    fetchRelayConstraint()
    notifyWidgetRefresh()
  end, 5000)
end

function onCitySelect(index, _text)
  selectedCityIndex = tonumber(index) or 0
  local c = currentCountry()
  if not c then
    return
  end
  local args: { string }
  if selectedCityIndex >= 1 and selectedCityIndex <= #c.cities then
    local city = c.cities[selectedCityIndex]
    constraintCity = city.code
    args = { "mullvad", "relay", "set", "location", c.code, city.code }
  else
    constraintCity = ""
    args = { "mullvad", "relay", "set", "location", c.code }
  end
  render()
  noctalia.runAsync(args, function(res)
    if res.exitCode ~= 0 then
      noctalia.notifyError("Mullvad VPN", "Failed to update relay city")
    end
    fetchStatus()
    fetchRelayConstraint()
    notifyWidgetRefresh()
  end, 5000)
end

function onToggleAutoConnect()
  local nextVal = not autoConnect
  autoConnect = nextVal
  render()
  noctalia.runAsync({ "mullvad", "auto-connect", "set", nextVal and "on" or "off" }, function(res)
    if res.exitCode ~= 0 then
      noctalia.notifyError("Mullvad VPN", "Failed to update auto-connect")
    end
    fetchSettings()
  end, 3000)
end

function onToggleLockdown()
  local nextVal = not lockdownMode
  lockdownMode = nextVal
  render()
  noctalia.runAsync({ "mullvad", "lockdown-mode", "set", nextVal and "on" or "off" }, function(res)
    if res.exitCode ~= 0 then
      noctalia.notifyError("Mullvad VPN", "Failed to update lockdown mode")
    end
    fetchSettings()
    fetchStatus()
    notifyWidgetRefresh()
  end, 3000)
end

function onToggleLan()
  local nextVal = not allowLan
  allowLan = nextVal
  render()
  noctalia.runAsync({ "mullvad", "lan", "set", nextVal and "allow" or "block" }, function(res)
    if res.exitCode ~= 0 then
      noctalia.notifyError("Mullvad VPN", "Failed to update LAN sharing")
    end
    fetchSettings()
  end, 3000)
end

function onOpenGui()
  noctalia.runAsync({ "mullvad-vpn" })
  panel.close()
end
