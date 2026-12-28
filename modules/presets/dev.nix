{ den, ... }:
{
  # Full graphical dev preset (CLI tooling + GUI editors/terminals).
  den.aspects.preset-dev = {
    includes = with den.aspects; [
      preset-dev-cli
      zed
      vscode
      foot
      alacritty
      herdr
    ];
  };
}
