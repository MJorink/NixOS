# Epic Games Launcher (the native Linux build, from nixpkgs) and the Easy Anti-Cheat
# service, for Fortnite. Games run through the GE-Proton build the launcher downloads
# itself. EAC Linux v2 only works on a kernel it trusts: pair this with cachyos-eac.
{ config, ... }:
let
  inherit (config.my) username;

  fortniteUri = "com.epicgames.launcher://apps/fn:4fe75bbc5a674f4f9b356b5c90567da5:Fortnite?action=launch";
in
{
  flake.modules.nixos.epic-games =
    { pkgs, ... }:
    let
      # nixpkgs runs it in Steam's FHS env with a shared /tmp (EAC's installer fails
      # with error 203 behind a private one) and self-update disabled.
      package = pkgs.epic-games-launcher.override {
        extraPkgs =
          p: with p; [
            libsecret
            tpm2-tss
          ];
        # Render on the RTX 4060 (PRIME offload) rather than the iGPU.
        extraEnv = {
          __NV_PRIME_RENDER_OFFLOAD = "1";
          __NV_PRIME_RENDER_OFFLOAD_PROVIDER = "NVIDIA-G0";
          __GLX_VENDOR_LIBRARY_NAME = "nvidia";
          __VK_LAYER_NV_optimus = "NVIDIA_only";
          # Fortnite's DX12 pipelines (vkd3d-proton) overflow the driver's default
          # 1 GB shader cache, which then evicts and recompiles mid-match.
          __GL_SHADER_DISK_CACHE_SIZE = "12000000000";
          __GL_SHADER_DISK_CACHE_SKIP_CLEANUP = "1";
          # NVIDIA's VK_NV_raw_access_chains makes vkd3d-proton freeze/crash
          # Fortnite (Performance mode, which also runs on DX12 now).
          VKD3D_DISABLE_EXTENSIONS = "VK_NV_raw_access_chains";
          # Proton's native Wayland driver instead of Xwayland: one hop fewer
          # between the dGPU's frame and mutter compositing it on the iGPU.
          PROTON_ENABLE_WAYLAND = "1";
        };
      };
    in
    {
      environment.systemPackages = [ package ];

      # 32-bit Vulkan/GL for Proton
      hardware.graphics.enable32Bit = true;

      # GE-Proton uses the kernel's NT sync primitives when /dev/ntsync exists,
      # instead of emulating them with fsync/esync: less CPU-side stutter.
      boot.kernelModules = [ "ntsync" ];
      services.udev.extraRules = ''
        KERNEL=="ntsync", MODE="0666"
      '';

      # LAVD, CachyOS's sched_ext scheduler for games: it keeps the game's
      # latency-critical threads on the P-cores of the hybrid i7-13620H, where EEVDF
      # lets them land on E-cores mid-frame (Windows has Thread Director for this).
      # Switch or stop it at runtime with `scxctl` (e.g. `scxctl stop`).
      services.scx-loader = {
        enable = true;
        config.default_sched = "scx_lavd";
      };

      # The launcher installs Epic's EAC service (a plain glibc binary) into
      # /usr/local/bin through pkexec, then starts it with systemctl. NixOS doesn't
      # read units from /usr/lib/systemd/system, so they are declared here as well.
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
          # EAC service binary and the unit files its installer checks for
          "/usr/local/bin"
          "/usr/lib/systemd/system"
          # authorized users and product ids
          "/var/lib/easyanticheat_eos"
        ];
        users.${username}.directories = [
          # sign-in, settings, GE-Proton and the Proton prefixes
          ".local/share/com.epicgames.eglv2"
          # game installs (Fortnite alone is ~40 GB)
          "Games"
          # NVIDIA's shader cache: on the tmpfs home it is lost every boot (so every
          # first match recompiles everything) and it eats RAM besides.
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
