# Host-private VM plumbing. The nixpkgs qemu expects NixOS's
# `/run/opengl-driver` for its GBM/EGL drivers. Built from a non-NixOS host
# that path is absent, so virgl fails and aquamarine (Hyprland) gets no
# renderer. Point qemu at the Nix Mesa instead. Harmless on a real NixOS host.
{ pkgs, ... }:
let
  qemuGl = pkgs.symlinkJoin {
    name = "qemu-gl";
    paths = [ pkgs.qemu ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/qemu-system-x86_64 \
        --set GBM_BACKENDS_PATH ${pkgs.mesa}/lib/gbm \
        --set LIBGL_DRIVERS_PATH ${pkgs.mesa}/lib/dri \
        --prefix LD_LIBRARY_PATH : ${pkgs.mesa}/lib
    '';
  };
in
{
  virtualisation.vmVariant.virtualisation.qemu.package = qemuGl;
}
