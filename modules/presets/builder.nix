{ den, ... }:
{
  den.aspects.preset-builder = {
    includes = with den.aspects; [
      preset-common
      preset-dev-cli
    ];

    nixos = {
      nix.settings.trusted-users = [
        "root"
        "@wheel"
      ];
    };
  };
}
