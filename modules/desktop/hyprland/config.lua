-- Ported from the curated niri config so the compositors feel the same.
-- Hyprland's layout is dwindle/master, so niri's column actions map to the
-- closest equivalent or are dropped. Shell actions go through noctalia.
-- `@nixos:*` markers are rendered per host by nix-splice.

-- @nixos:next local mainMod = "@nixos:hyprland.mod@"
local mainMod = "SUPER"

hl.config({
    general = {
        gaps_in = 4,
        gaps_out = 4,
        border_size = 1,
        -- @nixos:next ["col.active_border"] = "rgb(@nixos:kroma.semantic.accent|5197ed@)",
        ["col.active_border"] = "rgb(5197ed)",
        -- @nixos:next ["col.inactive_border"] = "rgb(@nixos:kroma.semantic.border|323238@)",
        ["col.inactive_border"] = "rgb(323238)",
        layout = "dwindle",
    },
    decoration = {
        rounding = 12,
    },
    input = {
        -- @nixos:next kb_layout = "@nixos:keyboard.layout@",
        kb_layout = "us",
        -- @nixos:next kb_variant = "@nixos:keyboard.variant?@",
        kb_variant = "",
        numlock_by_default = true,
        sensitivity = 1.0,
        accel_profile = "flat",
        touchpad = {
            natural_scroll = true,
            ["tap-to-click"] = true,
        },
    },
    binds = {
        workspace_back_and_forth = true,
    },
    misc = {
        disable_hyprland_logo = true,
        focus_on_activate = true,
    },
})

hl.window_rule({
    name = "gnome-rounding",
    match = { class = "^org\\.gnome\\." },
    rounding = 12,
})

hl.window_rule({
    name = "float-dialogs",
    match = {
        class = "^(gnome-control-center|pavucontrol|nm-connection-editor|org\\.gnome\\.Calculator|gnome-calculator|galculator|blueman-manager|org\\.gnome\\.Nautilus|xdg-desktop-portal)$",
    },
    float = true,
})

hl.window_rule({
    name = "steam-toasts",
    match = { class = "^steam$", title = "^notificationtoasts_\\d+_desktop$" },
    float = true,
    move = "10 10",
    no_focus = true,
})

hl.window_rule({
    name = "pip-and-zoom",
    match = { class = "^(firefox|zen|zoom)$", title = "^Picture-in-Picture$" },
    float = true,
})

-- === System & Overview ===
-- niri's overview/hotkey-overlay have no built-in Hyprland equivalent.

-- Shared launchers, media, focus, move, and window binds from chord.
-- @nixos:chord.hyprlandLuaBinds

-- === Monitor Navigation ===
hl.bind(mainMod .. " + CTRL + left", hl.dsp.focus({ monitor = "left" }))
hl.bind(mainMod .. " + SHIFT + Page_Down", hl.dsp.focus({ monitor = "down" }))
hl.bind(mainMod .. " + SHIFT + Page_Up", hl.dsp.focus({ monitor = "up" }))
hl.bind(mainMod .. " + CTRL + right", hl.dsp.focus({ monitor = "right" }))
hl.bind(mainMod .. " + CTRL + H", hl.dsp.focus({ monitor = "left" }))
hl.bind(mainMod .. " + CTRL + J", hl.dsp.focus({ monitor = "down" }))
hl.bind(mainMod .. " + CTRL + K", hl.dsp.focus({ monitor = "up" }))
hl.bind(mainMod .. " + CTRL + L", hl.dsp.focus({ monitor = "right" }))

-- === Move to Monitor ===
hl.bind(mainMod .. " + SHIFT + CTRL + left", hl.dsp.window.move({ monitor = "left" }))
hl.bind(mainMod .. " + SHIFT + CTRL + down", hl.dsp.window.move({ monitor = "down" }))
hl.bind(mainMod .. " + SHIFT + CTRL + up", hl.dsp.window.move({ monitor = "up" }))
hl.bind(mainMod .. " + SHIFT + CTRL + right", hl.dsp.window.move({ monitor = "right" }))
hl.bind(mainMod .. " + SHIFT + CTRL + H", hl.dsp.window.move({ monitor = "left" }))
hl.bind(mainMod .. " + SHIFT + CTRL + J", hl.dsp.window.move({ monitor = "down" }))
hl.bind(mainMod .. " + SHIFT + CTRL + K", hl.dsp.window.move({ monitor = "up" }))
hl.bind(mainMod .. " + SHIFT + CTRL + L", hl.dsp.window.move({ monitor = "right" }))

-- === Workspace Navigation ===
hl.bind(mainMod .. " + Page_Down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + Page_Up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + U", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + I", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + CTRL + down", hl.dsp.window.move({ workspace = "e+1" }))
hl.bind(mainMod .. " + CTRL + up", hl.dsp.window.move({ workspace = "e-1" }))
hl.bind(mainMod .. " + CTRL + U", hl.dsp.window.move({ workspace = "e+1" }))
hl.bind(mainMod .. " + CTRL + I", hl.dsp.window.move({ workspace = "e-1" }))

-- === Mouse Wheel Navigation ===
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + CTRL + mouse_down", hl.dsp.window.move({ workspace = "e+1" }))
hl.bind(mainMod .. " + CTRL + mouse_up", hl.dsp.window.move({ workspace = "e-1" }))

-- === Numbered Workspaces ===
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- === Sizing & Layout ===
hl.bind(mainMod .. " + R", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + C", hl.dsp.window.center())
hl.bind(mainMod .. " + minus", hl.dsp.window.resize({ x = -10, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + equal", hl.dsp.window.resize({ x = 10, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + minus", hl.dsp.window.resize({ x = 0, y = -10, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + equal", hl.dsp.window.resize({ x = 0, y = 10, relative = true }), { repeating = true })

-- === Screenshots ===
hl.bind("XF86SelectiveScreenshot", hl.dsp.exec_cmd("noctalia msg screenshot-region"))
hl.bind("CTRL + XF86SelectiveScreenshot", hl.dsp.exec_cmd("noctalia msg screenshot-fullscreen"))
hl.bind("ALT + XF86SelectiveScreenshot", hl.dsp.exec_cmd("noctalia msg screenshot-window"))
hl.bind("Print", hl.dsp.exec_cmd("noctalia msg screenshot-region"))
hl.bind("CTRL + Print", hl.dsp.exec_cmd("noctalia msg screenshot-fullscreen"))
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("noctalia msg screenshot-region"))

-- === System Controls ===
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.dpms())

-- @nixos:hyprland.monitor?
-- @nixos:hyprlandExtra?
