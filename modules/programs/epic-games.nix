# Epic Games Launcher (the native Linux build) and the Easy Anti-Cheat service, for
# Fortnite. Games run through the GE-Proton build the launcher downloads itself.
# EAC Linux v2 only works on a kernel it trusts: pair this with the cachyos-eac module.
{ config, ... }:
let
  inherit (config.my) username;

  fortniteUri = "com.epicgames.launcher://apps/fn:4fe75bbc5a674f4f9b356b5c90567da5:Fortnite?action=launch";
in
{
  flake.modules.nixos.epic-games =
    { lib, pkgs, ... }:
    let
      # CachyOS's repackaging of Epic's build. The mirror drops a version once a newer
      # one lands: bump version and hash together then.
      unwrapped = pkgs.stdenvNoCC.mkDerivation rec {
        pname = "epic-games-launcher-unwrapped";
        version = "0.127.0";
        src = pkgs.fetchurl {
          url = "https://mirror.cachyos.org/repo/x86_64/cachyos/epic-games-launcher-bin-${version}-1-x86_64.pkg.tar.zst";
          hash = "sha256-SgjI7MH+yQQQ4AK0OTwRmNgQYQz2Iz/FQAZkAMbNf24=";
        };
        sourceRoot = ".";
        nativeBuildInputs = [ pkgs.zstd ];
        dontBuild = true;
        dontFixup = true; # runs in the FHS env below, as shipped

        installPhase = ''
          runHook preInstall
          mkdir -p $out/lib $out/share
          cp -a usr/lib/epic-games-launcher $out/lib/
          cp -a usr/share/icons $out/share/
          runHook postInstall
        '';

        meta = {
          description = "Official Epic Games Store launcher";
          homepage = "https://launcher.epicgames.com/";
          license = lib.licenses.unfree;
          sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
          platforms = [ "x86_64-linux" ];
        };
      };

      # Steam's FHS environment: the launcher itself, and Proton, the Steam Linux
      # Runtime and Easy Anti-Cheat's setup tool it starts, all expect a regular distro.
      fhs =
        (pkgs.steam.override {
          # EAC's installer fails with error 203 behind a private /tmp.
          privateTmp = false;
          extraPkgs =
            p: with p; [
              webkitgtk_4_1
              libsoup_3
              gtk3
              libayatana-appindicator
              libsecret
              tpm2-tss
            ];
          # libsoup needs glib-networking for TLS (the Steam profile unsets this).
          extraProfile = ''
            export GIO_EXTRA_MODULES=${pkgs.glib-networking}/lib/gio/modules
          '';
        }).run;

      launcher = pkgs.writeShellApplication {
        name = "epic-games-launcher";
        text = ''
          # The store is read-only; updates come through this flake.
          export EGL_DISABLE_SELF_UPDATE=1
          # Render on the RTX 4060 (PRIME offload) rather than the iGPU.
          export __NV_PRIME_RENDER_OFFLOAD=1
          export __NV_PRIME_RENDER_OFFLOAD_PROVIDER=NVIDIA-G0
          export __GLX_VENDOR_LIBRARY_NAME=nvidia
          export __VK_LAYER_NV_optimus=NVIDIA_only
          exec ${lib.getExe fhs} ${unwrapped}/lib/epic-games-launcher/bin/EpicGamesLauncher "$@"
        '';
      };

      desktopItem = pkgs.makeDesktopItem {
        name = "epic-games-launcher";
        desktopName = "Epic Games Launcher";
        comment = "Epic Games Launcher";
        exec = "epic-games-launcher %u";
        icon = "EpicGamesLauncher";
        categories = [ "Game" ];
        startupWMClass = "EpicGamesLauncher";
        mimeTypes = [ "x-scheme-handler/com.epicgames.launcher" ];
      };

      package = pkgs.symlinkJoin {
        name = "epic-games-launcher-${unwrapped.version}";
        paths = [
          launcher
          desktopItem
          unwrapped
        ];
        meta = unwrapped.meta // {
          mainProgram = "epic-games-launcher";
        };
      };
    in
    {
      environment.systemPackages = [ package ];

      # 32-bit Vulkan/GL for Proton
      hardware.graphics.enable32Bit = true;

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
