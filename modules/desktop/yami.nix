{ inputs, config, ... }:
let
  inherit (config.my) username;
in
{
  flake.modules.nixos.yami = {
    imports = [ inputs.yami.nixosModules.default ];

    programs.yami = {
      enable = true;
      loginScreen.user = username;
    };
  };

  flake.modules.homeManager.yami = {
    imports = [ inputs.yami.homeManagerModules.default ];

    programs.yami.enable = true;
  };
}
