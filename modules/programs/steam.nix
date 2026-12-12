{ config, ... }:
let
  inherit (config.my) username;
in
{
  flake.modules.nixos.steam = {
    programs.steam = {
      enable = true;
      remotePlay.openFirewall = false;
      localNetworkGameTransfers.openFirewall = false;
    };

    preservation.preserveAt."/persistent".users.${username}.directories = [
      ".local/share/Steam"
      ".steam"
    ];
  };
}
