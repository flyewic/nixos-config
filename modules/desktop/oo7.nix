{ lib, ... }:
{
  den.aspects.oo7.nixos =
    { pkgs, ... }:
    {
      services.oo7.enable = true;
      # niri's module turns gnome-keyring on with mkDefault. Both daemons
      # claim org.freedesktop.secrets.
      services.gnome.gnome-keyring.enable = false;

      # Upstream services.oo7 only enables pam_oo7 for login and passwd, not greetd.
      security.pam.services.greetd.oo7.enable = true;

      # Provide org.gnome.keyring.SystemPrompter (gcr-prompter) so interactive unlock
      # requests show a dialog instead of hanging D-Bus clients (gh, Bitwarden, oo7-cli).
      services.dbus.packages = [ pkgs.gcr_4 ];
      environment.systemPackages = [ pkgs.gcr_4 ];

      # Defining config.Hyprland replaces the portals.conf shipped with Hyprland,
      # which is only `default=hyprland;gtk`. oo7-portal.portal is UseIn=gnome.
      xdg.portal.config = {
        umbriel = {
          default = [
            "umbriel"
            "gtk"
          ];
          "org.freedesktop.impl.portal.FileChooser" = [
            "luciole"
            "gtk"
          ];
          "org.freedesktop.impl.portal.Secret" = lib.mkForce [ "oo7-portal" ];
        };
        Hyprland = {
          default = [
            "hyprland"
            "gtk"
          ];
          "org.freedesktop.impl.portal.Secret" = lib.mkForce [ "oo7-portal" ];
        };
        niri."org.freedesktop.impl.portal.Secret" = lib.mkForce [ "oo7-portal" ];
        river."org.freedesktop.impl.portal.Secret" = lib.mkForce [ "oo7-portal" ];
      };
    };
}
