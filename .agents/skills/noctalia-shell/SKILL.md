---
name: noctalia-shell
description: Guardrails for configuring Noctalia Shell v5, Noctalia Greeter, custom palettes, and Luau plugins. Load before touching noctalia.nix, greetd.nix, theme.nix, or any Luau plugin.
---

# Noctalia Shell v5 & Greeter Guardrails

## 1. Verify against the installed Nix store source, never guess
Noctalia v5 evolves fast. Before editing palettes, `config.toml`, or Luau plugins, inspect the exact version pinned in `nixpkgs` (its docs, `plugin-api.json`, and C++ source) instead of assuming API shapes.

```bash
# Find the built noctalia binary and source/assets
nix eval --raw .#nixosConfigurations.vm.config.environment.systemPackages
```

## 2. Luau plugins (`plugin.toml`, `widget.luau`, `panel.luau`)
- **Always lint before building the VM**:
  ```bash
  noctalia plugins lint <plugin-dir>
  ```
  Zero errors and zero warnings is the bar.
- **`plugin_api` version**: Match the exact `plugin_api` supported by the pinned Noctalia build (`63` on v5.8.0). Older numbers get rejected as incompatible.
- **`noctalia.runAsync` return shape**:
  - With callback: `noctalia.runAsync(argv, cb, timeoutMs)` passes `CommandResult { exitCode, stdout, stderr, timedOut }` to `cb`. Check `res.exitCode == 0`, **never** `res.ok` (`ok` only exists on `HttpResponse`).
  - Detached app launch: `noctalia.runAsync({ "binary" })` with **no callback** starts a detached process that outlives the panel.
- **Bar widget IDs**: Reference plugin bar entries in `bar.default.end` as canonical `"author/plugin:entry"` (e.g. `"flye/klang:bar"`), with **no** `plugin:` prefix.
- **System PATH**: `systemd.user.services.noctalia` must include `path = [ "/run/current-system/sw" ]` (plus any explicit packages) so plugins can spawn CLI tools like `klang` and `klang-gui`.

## 3. Custom palettes & theming
- **Format 2 JSON requires terminal blocks**: `parsePaletteFile` in Noctalia v5 requires both `dark.terminal` and `light.terminal` keys in `~/.config/noctalia/palettes/<name>.json`. Missing them causes a silent fallback to the built-in palette.
- **Disable setup wizard and external templates**: Set `shell.setup_wizard_enabled = false` and disable `theme.templates` in `~/.config/noctalia/config.toml` so Noctalia doesn't overwrite declarative theme settings on first boot.
- **Noctalia Greeter**: Setting colors alone is not enough; set `appearance.scheme = "Synced"` and `appearance.theme_mode = "dark"` alongside the full palette table in `services.displayManager.noctalia-greeter.settings.appearance`.
