{ config, lib, ... }:
let
  user = config.identity.username;
in
{
  # Graphical greetd greeter from Noctalia. Automatically picks up installed
  # Wayland sessions (niri, hyprland, river) and respects per-host keyboard
  # layout and default compositor.
  # type: greetd :: HostAspectFn
  den.aspects.greetd =
    { host, ... }:
    {
      nixos = {
        services.displayManager.noctalia-greeter = {
          enable = true;
          passwordlessSyncUsers = [ user ];
          settings = {
            appearance.hide_logo = true;
            user.default = user;
            session = lib.optionalAttrs (host.compositor != null) {
              default = host.compositor;
            };
            keyboard = {
              layout = host.keyboard.layout;
            }
            // lib.optionalAttrs (host.keyboard.variant != "") {
              variant = host.keyboard.variant;
            };
          };
        };

        # Upstream greetd uses Type=idle to keep text greeters from colliding
        # with console output, which stalls graphical greeters behind unrelated
        # background boot jobs.
        systemd.services.greetd.serviceConfig.Type = lib.mkForce "simple";
      };
    };
}
