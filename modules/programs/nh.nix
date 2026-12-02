{ config, ... }:
let
  inherit (config.my) flakePath;
in
{
  flake.modules.nixos.nh = {
    programs.nh = {
      enable = true;
      flake = flakePath;
      clean = {
        enable = true;
        extraArgs = "--keep-since 7d --keep 5";
      };
    };
  };
}
