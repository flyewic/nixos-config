{ inputs, ... }:
{
  # type: nixos :: NixosModule
  den.aspects.omp.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.omp
      ];
    };
}
