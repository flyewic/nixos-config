{ inputs, lib, ... }:
let
  appDir = ./herdr/herdr-app;

  # Recursively copy every file under a subdirectory of ./herdr/herdr-app
  # into `xdg.config.files."herdr-app/<subDir>/<rel>"`.
  # Copy instead of symlinking because herdr-app rejects paths that
  # canonicalize outside `~/.config/herdr-app` (e.g. into `/nix/store`).
  mapSubDir =
    subDir:
    let
      root = appDir + "/${subDir}";
      rootStr = toString root + "/";
      files = builtins.filter (
        f:
        let
          name = baseNameOf (toString f);
        in
        !(lib.hasSuffix ".d.ts" name) && name != "jsconfig.json"
      ) (lib.filesystem.listFilesRecursive root);
    in
    builtins.listToAttrs (
      map (f: {
        name = "herdr-app/${subDir}/${lib.removePrefix rootStr (toString f)}";
        value = {
          type = "copy";
          permissions = "0644";
          source = f;
        };
      }) files
    );
in
{
  den.aspects.herdr = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      let
        llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      in
      {
        environment.systemPackages = [
          llmAgents.herdr-core
          llmAgents.herdr-app
        ];
      };

    # type: hjem :: HjemModule
    hjem =
      { options, pkgs, ... }:
      let
        llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      in
      {
        config =
          lib.optionalAttrs (options ? kroma) {
            kroma.targets.herdr.enable = true;
          }
          // lib.optionalAttrs (options ? agents) {
            agents.skillPackages = [ llmAgents.herdr-core ];
          }
          // {
            chord.targets.herdr = {
              enable = true;
              extraGlobal = {
                "alt+1" = "space.select:1";
                "alt+2" = "space.select:2";
                "alt+3" = "space.select:3";
                "alt+4" = "space.select:4";
                "alt+5" = "space.select:5";
                "alt+6" = "space.select:6";
                "alt+7" = "space.select:7";
                "alt+8" = "space.select:8";
                "alt+9" = "space.select:9";
                "ctrl+1" = "tab.select:1";
                "ctrl+2" = "tab.select:2";
                "ctrl+3" = "tab.select:3";
                "ctrl+4" = "tab.select:4";
                "ctrl+5" = "tab.select:5";
                "ctrl+6" = "tab.select:6";
                "ctrl+7" = "tab.select:7";
                "ctrl+8" = "tab.select:8";
                "ctrl+9" = "tab.select:9";
                "alt+f" = "scratch.toggle";
                "alt+shift+h" = "pane.swap:left";
                "alt+shift+j" = "pane.swap:down";
                "alt+shift+k" = "pane.swap:up";
                "alt+shift+l" = "pane.swap:right";
                "ctrl+shift+pagedown" = "space.next";
                "ctrl+shift+pageup" = "space.prev";
                "ctrl+alt+up" = "space.prev";
                "ctrl+alt+down" = "space.next";
                "alt+shift+down" = "agent.next";
                "alt+shift+up" = "agent.prev";
                "ctrl+shift+slash" = "app.help";
                "ctrl+shift+question" = "app.help";
                "ctrl+shift+b" = "layout.toggle:sidebar";
                "ctrl+shift+n" = "space.new";
                "alt+s" = "space.new";
                "ctrl+shift+p" = "app.palette";
                "ctrl+p" = "mod.open:bar";
                "ctrl+comma" = "app.settings";
                "ctrl+shift+l" = "layout.switch";
                "alt+shift+s" = "space.rename";
                "alt+shift+r" = "tab.rename";
                "f2" = "tab.rename";
                "shift+f2" = "space.rename";
              };
              extraTerminal = {
                "ctrl+backspace" = "send:${builtins.fromJSON ''"\u0017"''}";
                "ctrl+left" = "send:${builtins.fromJSON ''"\u001bb"''}";
                "ctrl+right" = "send:${builtins.fromJSON ''"\u001bf"''}";
                "ctrl+v" = "terminal.paste_image";
              };
            };

            xdg.config.files = {
              "herdr-core/config.toml".source = ./herdr/herdr-core/config.toml;
              # Copy mutable JSON configs as writable so herdr-app can save UI changes cleanly.
              "herdr-app/settings.json" = {
                type = "copy";
                permissions = "0644";
                source = ./herdr/herdr-app/settings.json;
              };
            }
            // mapSubDir "layouts"
            // mapSubDir "mods";
          };
      };
  };
}
