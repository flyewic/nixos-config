{ config, ... }:
let
  gitId = config.identity.git;
in
{
  den.aspects.git.hjem = {
    rum.programs.git = {
      enable = true;
      settings.user = {
        name = gitId.name;
        email = gitId.email;
      };
    };
  };
}
