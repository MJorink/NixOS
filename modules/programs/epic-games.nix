{ config, ... }:
let
  inherit (config.my) username;

  fortniteUri = "com.epicgames.launcher://apps/fn:4fe75bbc5a674f4f9b356b5c90567da5:Fortnite?action=launch";
in
{
  flake.modules.nixos.epic-games =
    { pkgs, ... }:
    let
      package = pkgs.epic-games-launcher.override {
        extraPkgs =
          p: with p; [
            libsecret
            tpm2-tss
          ];
        extraEnv = {
          __NV_PRIME_RENDER_OFFLOAD = "1";
          __NV_PRIME_RENDER_OFFLOAD_PROVIDER = "NVIDIA-G0";
          __GLX_VENDOR_LIBRARY_NAME = "nvidia";
          __VK_LAYER_NV_optimus = "NVIDIA_only";
          __GL_SHADER_DISK_CACHE_SIZE = "12000000000";
          __GL_SHADER_DISK_CACHE_SKIP_CLEANUP = "1";
          VKD3D_DISABLE_EXTENSIONS = "VK_NV_raw_access_chains";
          PROTON_ENABLE_WAYLAND = "1";
          MANGOHUD = "1";
        };
      };
    in
    {
      environment.systemPackages = [ package ];

      hardware.graphics.enable32Bit = true;

      boot.kernelModules = [ "ntsync" ];
      services.udev.extraRules = ''
        KERNEL=="ntsync", MODE="0666"
      '';

      services.scx-loader = {
        enable = true;
        config.default_sched = "scx_lavd";
      };

      programs.nix-ld = {
        enable = true;
        libraries = with pkgs; [
          systemd
          stdenv.cc.cc.lib
        ];
      };

      systemd.sockets.easyanticheat_eos = {
        description = "Easy Anti-Cheat (Epic Online Services) - starts the anti-cheat service when a protected game launches";
        documentation = [ "https://easy.ac" ];
        wantedBy = [ "sockets.target" ];
        socketConfig.ListenSequentialPacket = "@easyanticheat_eos";
      };

      systemd.services.easyanticheat_eos = {
        description = "Easy Anti-Cheat (Epic Online Services)";
        documentation = [ "https://easy.ac" ];
        requires = [ "easyanticheat_eos.socket" ];
        startLimitIntervalSec = 10;
        startLimitBurst = 20;
        unitConfig.ConditionPathExists = "/usr/local/bin/easyanticheat_eos";
        environment.EAC_MODE_SERVICE = "1";
        serviceConfig = {
          ExecStart = "/usr/local/bin/easyanticheat_eos";
          Type = "notify";
          NotifyAccess = "main";
          NonBlocking = true;
          TimeoutStartSec = 10;
        };
      };

      preservation.preserveAt."/persistent" = {
        directories = [
          "/usr/local/bin"
          "/usr/lib/systemd/system"
          "/var/lib/easyanticheat_eos"
        ];
        users.${username}.directories = [
          ".local/share/com.epicgames.eglv2"
          "Games"
          ".cache/nvidia"
        ];
      };
    };

  flake.modules.homeManager.epic-games = {
    xdg.desktopEntries.fortnite = {
      name = "Fortnite";
      exec = "epic-games-launcher \"${fortniteUri}\"";
      icon = "EpicGamesLauncher";
      categories = [ "Game" ];
    };
  };
}
