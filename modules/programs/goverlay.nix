{ config, ... }:
let
  inherit (config.my) username;
in
{
  flake.modules.nixos.goverlay =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        goverlay
        mangohud
      ];

      preservation.preserveAt."/persistent".users.${username}.directories = [
        ".config/MangoHud"
        ".config/goverlay"
      ];
    };
}
