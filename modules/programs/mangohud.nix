{ config, ... }:
let
  inherit (config.my) username;
in
{
  flake.modules.nixos.mangohud =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        mangohud
      ];

      preservation.preserveAt."/persistent".users.${username}.directories = [
        ".config/MangoHud"
      ];
    };
}
