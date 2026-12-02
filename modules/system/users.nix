{ config, ... }:
let
  inherit (config.my) username;
in
{
  flake.modules.nixos.users =
    { pkgs, ... }:
    {
      users.mutableUsers = false;

      users.users.${username} = {
        isNormalUser = true;
        description = username;
        extraGroups = [
          "wheel"
          "networkmanager"
          "video"
          "audio"
          "input"
        ];
        hashedPasswordFile = "/persistent/passwords/${username}";
        shell = pkgs.fish;
      };

      users.users.root.hashedPassword = "!";
    };
}
