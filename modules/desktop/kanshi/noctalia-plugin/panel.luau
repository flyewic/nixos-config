--!nonstrict
-- Profile selector panel for kanshi (used when 3+ profiles are configured).

local profiles: { string } = {}
local activeProfile = ""
local closeButton = true

local function refreshAll() end

local function render()
  local header = {
    ui.label({
      text = "Display Profiles",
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

  local body = {}
  if #profiles == 0 then
    table.insert(
      body,
      ui.label({ text = "No kanshi profiles configured.", color = "on_surface_variant" })
    )
  else
    for _, name in ipairs(profiles) do
      local target = name
      local isActive = (name == activeProfile)
      table.insert(
        body,
        ui.button({
          text = isActive and `{name} (active)` or name,
          glyph = isActive and "check" or "monitor",
          onClick = function()
            activeProfile = target
            noctalia.state.set("kanshi.active", target)
            render()
            noctalia.runAsync({ "kanshictl", "switch", target }, function(res)
              if res.exitCode ~= 0 then
                noctalia.notifyError("Kanshi", `Failed to switch to {target}`)
              end
              refreshAll()
            end, 3000)
          end,
        })
      )
    end
  end

  panel.render(ui.column({ flexGrow = 1, gap = 12 }, {
    ui.row({ align = "center", justify = "space_between", gap = 8 }, header),
    ui.scroll({ flexGrow = 1, gap = 8 }, body),
  }))
end

refreshAll = function()
  local cachedProfiles = noctalia.state.get("kanshi.profiles")
  if type(cachedProfiles) == "table" then
    profiles = cachedProfiles
  end
  noctalia.runAsync({ "kanshictl", "status" }, function(res)
    if res.exitCode == 0 and type(res.stdout) == "string" then
      local current = res.stdout:match("^Current profile:%s*([^\r\n]+)")
      if current and current ~= "" and current ~= "(none)" then
        activeProfile = current
        noctalia.state.set("kanshi.active", activeProfile)
      end
    end
    render()
  end, 2000)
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
