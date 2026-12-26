{
  config,
  inputs,
  lib,
  ...
}:
let
  user = config.identity.username;
  riggCfg = (import ../../config/generated/apps.nix).rigg;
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
          # type: nixos :: NixosModule
          nixos =
            { config, pkgs, ... }:
            {
              imports = [ inputs.rigg.nixosModules.default ];

              hardware.graphics.enable32Bit = true;
              programs.gamescope.enable = true;

              systemd.tmpfiles.rules =
                lib.optional (!config.programs.steam.enable) "d /var/games 0755 ${user} users -"
                ++ [
                  "d ${riggCfg.savesDir} 0755 ${user} users -"
                ];

              programs.rigg = {
                enable = true;
                mangohudPackage = pkgs.mangohud;
                umuPackage = pkgs.umu-launcher;
                winetricksPackage = pkgs.winetricks;
                ludusaviPackage = pkgs.ludusavi;
                inherit (riggCfg)
                  savesDir
                  enableBuiltInFixes
                  enableSteamCompatTool
                  wireSteamCompatTools
                  defaultRunner
                  profiles
                  ;
                defaultProfiles = lib.mkDefault riggCfg.defaultProfiles;

                display = lib.mkIf (primary != null) {
                  inherit (primary) width height hdr;
                  refresh = builtins.floor (primary.refresh + 0.5);
                };

                runners.${riggCfg.defaultRunner} = {
                  package = pkgs.proton-ge-bin;
                  description = riggCfg.runnerDescription;
                };
              };
            };
        }
      )
    ];

    # type: hjem :: HjemModule
    hjem =
      { options, pkgs, ... }:
      {
        imports = [ inputs.rigg.hjemModules.default ];

        config = {
          programs.rigg = {
            enable = true;
            linkSteamCompatTools = true;
            runners.${riggCfg.defaultRunner}.package = pkgs.proton-ge-bin;
          };
        }
        // lib.optionalAttrs (options ? agents) {
          agents.commandSkills.rigg = {
            package = inputs.rigg.packages.${pkgs.stdenv.hostPlatform.system}.rigg;
            description = "Manage NixOS-native game launches, Steam Play compatibility (rigg-compat), umu-run prefixes, winetricks deps, companions, game fixes (built-in & Lutris), external savegames/ludusavi backups, and per-run logs with `rigg`. Use when configuring, debugging, or launching games on NixOS.";
          };
        };
      };
  };
}
