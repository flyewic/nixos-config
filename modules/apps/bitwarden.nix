{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.bitwarden.nixos =
    { pkgs, ... }:
    let
      # Bitwarden's default `memfd_secret` key container makes the kernel block
      # hibernation system-wide (`secretmem_active()`). Our swapfile lives
      # inside LUKS2-encrypted `cryptroot`, so `mlock` keeps runtime memory
      # locking while allowing hibernation.
      bitwarden = pkgs.symlinkJoin {
        name = "bitwarden-desktop-${pkgs.bitwarden-desktop.version}";
        paths = [ pkgs.bitwarden-desktop ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram "$out/bin/bitwarden" \
            --set SECURE_KEY_CONTAINER_BACKEND mlock \
            --set NIXOS_OZONE_WL 1
        '';
        inherit (pkgs.bitwarden-desktop) meta;
      };
    in
    {
      environment.systemPackages = [ bitwarden ];
    };
}
