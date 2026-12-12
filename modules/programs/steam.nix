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

        # The MangoHud Vulkan layer has to be inside Steam's FHS sandbox for
        # MANGOHUD=1 to find it.
        extraPackages = [ pkgs.mangohud ];

        # Steam has no global launch options, but games inherit its environment:
        # run every game on the NVIDIA dGPU with the MangoHud overlay. This also
        # keeps the dGPU awake while Steam is open. Per game, `MANGOHUD=0 %command%`
        # turns the overlay off; OpenGL games need `mangohud %command%` instead.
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
      ];
    };
}
