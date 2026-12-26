{ config, den, ... }:
let
  user = config.identity.username;
  hostData = (builtins.fromJSON (builtins.readFile ../../../config/generated/hosts.json)).desktop;
in
{
  den.hosts.x86_64-linux.desktop = hostData // {
    users.${user} = { };
  };

  den.aspects.desktop = {
    includes = with den.aspects; [
      boot
      disko
      preset-workstation
    ];

    nixos.imports = [
      ./_disk.nix
      ./_hardware.nix
    ];

    hjem = {
      xdg.config.files = {
        "klang/config.toml" = {
          source = ./_klang/config.toml;
          type = "copy";
        };
        "klang/devices.toml" = {
          source = ./_klang/devices.toml;
          type = "copy";
        };
        "klang/gui.toml" = {
          source = ./_klang/gui.toml;
          type = "copy";
        };
        "klang/midi.toml" = {
          source = ./_klang/midi.toml;
          type = "copy";
        };
        "klang/profiles/default.toml" = {
          source = ./_klang/profiles/default.toml;
          type = "copy";
        };
      };
    };
  };
}
