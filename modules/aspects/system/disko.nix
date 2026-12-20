{ inputs, ... }:
{
  flake-file.inputs.disko = {
    url = "github:nix-community/disko";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.disko.nixos = {
    imports = [ inputs.disko.nixosModules.disko ];

    # All disko hosts use LUKS2 (allowDiscards) + btrfs on NVMe.
    services.fstrim.enable = true;
    services.btrfs.autoScrub = {
      enable = true;
      interval = "monthly";
      fileSystems = [ "/" ];
    };
  };
}
