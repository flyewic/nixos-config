{
  config,
  inputs,
  lib,
  ...
}:
let
  user = config.identity.username;
  selectPrimaryDisplay =
    displays:
    let
      entries = lib.attrValues displays;
      primaries = lib.filter (d: d.primary) entries;
    in
    if primaries != [ ] then
      builtins.head primaries
    else if entries != [ ] then
      builtins.head entries
    else
      null;
in
{
  flake-file.inputs.rigg = {
    url = "github:flyewic/rigg";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.rigg = {
    includes = [
      (
        { host, ... }:
        let
          primary = selectPrimaryDisplay (host.displays or { });
        in
        {
          nixos =
            { pkgs, ... }:
            {
              imports = [ inputs.rigg.nixosModules.default ];

              programs.gamemode.enable = true;
              programs.gamescope.enable = true;

              systemd.tmpfiles.rules = [
                "d /var/games 0755 ${user} users -"
                "d /var/games/saves 0755 ${user} users -"
              ];

              programs.rigg = {
                enable = true;
                mangohudPackage = pkgs.mangohud;
                umuPackage = pkgs.umu-launcher;
                winetricksPackage = pkgs.winetricks;
                ludusaviPackage = pkgs.ludusavi;
                savesDir = "/var/games/saves";
                enableBuiltInFixes = true;
                enableSteamCompatTool = true;
                wireSteamCompatTools = true;
                defaultProfiles = lib.mkDefault [ "base" ];
                defaultRunner = "ge";

                display = lib.mkIf (primary != null) {
                  inherit (primary) width height hdr;
                  refresh = builtins.floor (primary.refresh + 0.5);
                };

                runners.ge = {
                  package = pkgs.proton-ge-bin;
                  description = "GE-Proton (nixpkgs)";
                };

                profiles = {
                  base = {
                    systemdScope = true;
                    gamemode = true;
                  };
                  hud.mangohud = true;
                  hdr.gamescope = {
                    enabled = true;
                    hdr = true;
                  };
                  competitive = {
                    env.SDL_VIDEODRIVER = "wayland";
                    gamescope = {
                      enabled = true;
                      extraArgs = [ "--immediate-flips" ];
                    };
                  };
                };
              };
            };
        }
      )
    ];

    hjem =
      { pkgs, ... }:
      {
        imports = [ inputs.rigg.hjemModules.default ];

        programs.rigg = {
          enable = true;
          linkSteamCompatTools = true;
          runners.ge.package = pkgs.proton-ge-bin;
        };

        agents.commandSkills.rigg = {
          package = inputs.rigg.packages.${pkgs.stdenv.hostPlatform.system}.rigg;
          description = "Manage NixOS-native game launches, Steam Play compatibility (rigg-compat), umu-run prefixes, winetricks deps, companions, game fixes (built-in & Lutris), external savegames/ludusavi backups, and per-run logs with `rigg`. Use when configuring, debugging, or launching games on NixOS.";
        };
      };
  };
}
