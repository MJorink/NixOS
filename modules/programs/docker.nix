{ config, ... }:
let
  inherit (config.my) username;
in
{
  flake.modules.nixos.docker = {
    virtualisation.docker.enable = true;

    # docker group = root-equivalent, but needed for `docker compose` without sudo
    users.users.${username}.extraGroups = [ "docker" ];

    # images, containers and named volumes (databases!) survive reboots
    preservation.preserveAt."/persistent".directories = [ "/var/lib/docker" ];
  };
}
