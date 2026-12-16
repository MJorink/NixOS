{ config, ... }:
let
  inherit (config.my) username;
in
{
  flake.modules.nixos.steam =
    { pkgs, ... }:
    {
      programs.steam = {
        enable = true;
        remotePlay.openFirewall = false;
        localNetworkGameTransfers.openFirewall = false;

        extraPackages = [ pkgs.mangohud ];

        package = pkgs.steam.override {
          extraEnv = {
            __NV_PRIME_RENDER_OFFLOAD = "1";
            __NV_PRIME_RENDER_OFFLOAD_PROVIDER = "NVIDIA-G0";
            __GLX_VENDOR_LIBRARY_NAME = "nvidia";
            __VK_LAYER_NV_optimus = "NVIDIA_only";
            MANGOHUD = "1";
          };
        };
      };

      # Applies the Adwaita-for-Steam skin. Its options live in dconf (already
      # persisted) and the skin is written into Steam's own directory.
      environment.systemPackages = [ pkgs.adwsteamgtk ];

      # The Keychron Link-KM 2.4 GHz receiver (3434:d026) exposes a phantom
      # joystick, which Steam and Proton pick up as a controller. Untag it and
      # lock its nodes. This runs at 61, after 60-input-id sets
      # ID_INPUT_JOYSTICK and before 70-uaccess would grant the seat user an ACL.
      services.udev.packages = [
        (pkgs.writeTextDir "lib/udev/rules.d/61-keychron-no-joystick.rules" ''
          SUBSYSTEM=="input", KERNEL=="js*|event*", ENV{ID_INPUT_JOYSTICK}=="1", ATTRS{idVendor}=="3434", ATTRS{idProduct}=="d026", ENV{ID_INPUT_JOYSTICK}="", MODE:="0000", GROUP:="root"
        '')
      ];

      preservation.preserveAt."/persistent".users.${username}.directories = [
        ".local/share/Steam"
        ".steam"
        ".config/AdwSteamGtk" # custom CSS
      ];
    };
}
