{ config, ... }:
let
  inherit (config.my) username;
in
{
  flake.modules.nixos.docker = {
    virtualisation.docker.enable = true;

    users.users.${username}.extraGroups = [ "docker" ];

    preservation.preserveAt."/persistent".directories = [ "/var/lib/docker" ];
  };
}
