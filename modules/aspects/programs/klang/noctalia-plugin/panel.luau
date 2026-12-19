--!nonstrict
-- Interactive Noctalia panel for klangd: status, profile switcher, virtual
-- channel mute/gain controls, undo/redo, and klang-gui launcher.

local statusLine = "Checking klangd…"
local activeProfile = ""
local profiles: { string } = {}
local profileIndex = 0
local channels: { { id: string, name: string, muted: boolean, gain: number } } = {}
local closeButton = true

local function section(title, control)
  return ui.column({ gap = 8 }, {
    ui.label({ text = title, fontWeight = "medium", color = "on_surface_variant" }),
    control,
  })
end

local function refreshAll() end

local function render()
  local header = {
    ui.label({
      text = "Klang Audio",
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

  local body = {
    ui.label({ text = statusLine, color = "on_surface_variant" }),
  }

  if #profiles > 0 then
    table.insert(
      body,
      section(
        "Profile",
        ui.select({
          options = profiles,
          selectedIndex = profileIndex,
          onChange = "onProfileSelect",
        })
      )
    )
  end

  if #channels > 0 then
    local rows = {}
    for _, ch in ipairs(channels) do
      local target = ch.id
      local gainLabel = string.format("%.1f dB", ch.gain)
      table.insert(
        rows,
        ui.column({ gap = 4 }, {
          ui.row({ align = "center", gap = 8 }, {
            ui.label({ text = ch.name, color = "on_surface", flexGrow = 1 }),
            ui.label({ text = gainLabel, color = "on_surface_variant" }),
            ui.button({
              glyph = ch.muted and "volume-x" or "volume-2",
              onClick = function()
                ch.muted = not ch.muted
                render()
                noctalia.runAsync({ "klang", "mute", target, "toggle" }, function()
                  refreshAll()
                end, 3000)
              end,
            }),
          }),
          ui.slider({
            min = -36,
            max = 12,
            step = 1,
            value = ch.gain,
            onChange = function(val)
              local db = tonumber(val) or 0
              ch.gain = db
              render()
              noctalia.runAsync({ "klang", "gain", target, tostring(db) })
            end,
          }),
        })
      )
    end
    table.insert(body, section("Virtual Channels", ui.column({ gap = 12 }, rows)))
  else
    table.insert(
      body,
      section(
        "Virtual Channels",
        ui.label({ text = "No virtual channels found.", color = "on_surface_variant" })
      )
    )
  end

  table.insert(
    body,
    ui.row({ gap = 8, align = "center" }, {
      ui.button({ text = "Open Klang", glyph = "external-link", onClick = "onOpenDesktop" }),
      ui.button({ text = "Undo", onClick = "onUndo" }),
      ui.button({ text = "Redo", onClick = "onRedo" }),
    })
  )

  panel.render(ui.column({ flexGrow = 1, gap = 14 }, {
    ui.row({ align = "center", justify = "space_between", gap = 8 }, header),
    ui.scroll({ flexGrow = 1, gap = 14 }, body),
  }))
end

local function fetchStatus()
  noctalia.runAsync({ "klang", "--json", "status" }, function(res)
    if res.exitCode ~= 0 or not res.stdout then
      statusLine = "klangd offline"
      render()
      return
    end
    local data = noctalia.json.decode(res.stdout)
    if type(data) == "table" then
      activeProfile = tostring(data.active_profile or data.profile or "")
      local rate = data.sample_rate or data.rate
      local quantum = data.quantum
      local xruns = data.xruns or 0
      if rate and quantum then
        statusLine = `Running • {rate} Hz / {quantum} • xruns: {xruns}`
      else
        statusLine = `Running • xruns: {xruns}`
      end
      for i, name in ipairs(profiles) do
        if name == activeProfile then
          profileIndex = i - 1
          break
        end
      end
    else
      statusLine = "Running"
    end
    render()
  end, 3000)
end

local function fetchProfiles()
  noctalia.runAsync({ "klang", "--json", "profile", "list" }, function(res)
    if res.exitCode ~= 0 or not res.stdout then
      return
    end
    local data = noctalia.json.decode(res.stdout)
    local list = type(data) == "table" and (data.profiles or data) or {}
    local names: { string } = {}
    for _, item in ipairs(list) do
      if type(item) == "string" then
        table.insert(names, item)
      elseif type(item) == "table" and item.name then
        table.insert(names, tostring(item.name))
      end
    end
    profiles = names
    for i, name in ipairs(profiles) do
      if name == activeProfile then
        profileIndex = i - 1
        break
      end
    end
    render()
  end, 3000)
end

local function fetchChannels()
  noctalia.runAsync({ "klang", "--json", "virtual", "list" }, function(res)
    if res.exitCode ~= 0 or not res.stdout then
      return
    end
    local data = noctalia.json.decode(res.stdout)
    local list = type(data) == "table" and (data.devices or data.nodes or data.virtual or data) or {}
    local parsed = {}
    for _, item in ipairs(list) do
      if type(item) == "table" then
        local id = tostring(item.name or item.id or "")
        if id ~= "" then
          table.insert(parsed, {
            id = id,
            name = tostring(item.label or item.display_name or item.name or id),
            muted = item.muted == true,
            gain = tonumber(item.gain_db or item.gain) or 0,
          })
        end
      end
    end
    channels = parsed
    render()
  end, 3000)
end

refreshAll = function()
  fetchStatus()
  fetchProfiles()
  fetchChannels()
end

function onOpen(_context)
  closeButton = noctalia.getSetting("shell.show_close_buttons") ~= false
  render()
  refreshAll()
end

function onRefresh()
  refreshAll()
end

function onClose()
  panel.close()
end

function onProfileSelect(index, text)
  profileIndex = tonumber(index) or 0
  if text and text ~= "" then
    activeProfile = text
    noctalia.runAsync({ "klang", "profile", "load", text }, function(res)
      if res.exitCode == 0 then
        noctalia.notify("Klang", `Loaded profile: {text}`)
      else
        noctalia.notifyError("Klang", `Failed to load profile: {text}`)
      end
      refreshAll()
    end, 3000)
  end
  render()
end

function onOpenDesktop()
  noctalia.runAsync({ "klang-gui" })
  panel.close()
end

function onUndo()
  noctalia.runAsync({ "klang", "undo" }, function()
    refreshAll()
  end, 3000)
end

function onRedo()
  noctalia.runAsync({ "klang", "redo" }, function()
    refreshAll()
  end, 3000)
end
