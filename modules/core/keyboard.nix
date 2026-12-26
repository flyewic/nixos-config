{ lib, ... }:
{
  # Per-host keyboard layout. Hosts default to US; laptops override
  # `host.keyboard` to `se` / `nodeadkeys`. Console/initrd keymap setup is only
  # enabled when a host uses a non-US layout.
  # type: keyboard :: HostAspectFn
  den.aspects.keyboard =
    { host, ... }:
    let
      kb = host.keyboard;
      nonDefault = kb.layout != "us" || kb.variant != "";
    in
    {
      nixos = {
        console.useXkbConfig = lib.mkIf nonDefault true;
        console.earlySetup = lib.mkIf nonDefault true;

        boot.initrd.systemd.services."systemd-cryptsetup@" = lib.mkIf nonDefault {
          overrideStrategy = "asDropin";
          enableDefaultPath = false;
          after = [ "systemd-vconsole-setup.service" ];
          wants = [ "systemd-vconsole-setup.service" ];
        };

        services.xserver.xkb = {
          layout = kb.layout;
          variant = kb.variant;
        };
        environment.sessionVariables = {
          XKB_DEFAULT_LAYOUT = kb.layout;
          XKB_DEFAULT_VARIANT = kb.variant;
        };
      };
    };
}
