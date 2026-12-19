{ den, ... }:
{
  # A disposable QEMU/KVM box for the shared seat and dev tools.
  den.aspects.preset-vm.includes = with den.aspects; [
    preset-common
    preset-dev
    preset-graphical
    ambxst
    greetd
  ];
}
