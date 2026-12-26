{ inputs, ... }:
{
  # type: nixos :: NixosModule
  den.aspects.claude-code.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code
      ];
    };
}
