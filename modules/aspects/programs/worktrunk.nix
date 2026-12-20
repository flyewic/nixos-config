{ ... }:
{
  den.aspects.worktrunk = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          worktrunk
          delta
          cargo-cache
        ];
      };

    hjem = {
      xdg.config.files."worktrunk/config.toml".source = ./worktrunk/config.toml;
    };
  };
}
