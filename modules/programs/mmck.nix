# Launchers for the My Media Content Kingdom school project in ~/repos.
# The dev ones start the Docker backend, build (incrementally) and run the MAUI app,
# and stop the backend again when the app is closed. The production ones build with
# -c Release (AppEnvironment Production) and run against the hosted API, no backend.
{ config, ... }:
let
  inherit (config.my) username;
in
{
  flake.modules.nixos.mmck =
    { pkgs, ... }:
    {
      # The Android workload packs in ~/.dotnet ship generic-Linux binaries (aapt2, and for
      # Release builds the AOT compiler mono-aot-cross and the binutils it links with).
      # They bring their own LLVM/libc++ and only need these from the system.
      programs.nix-ld = {
        enable = true;
        libraries = with pkgs; [
          stdenv.cc.cc.lib
          zlib
        ];
      };

      preservation.preserveAt."/persistent".users.${username}.directories = [
        ".dotnet" # user-local workloads (maui-android); the SDK in the store is read-only
        ".nuget" # package cache, so builds don't redownload everything every boot
        ".android" # adb key, so the phone doesn't ask to authorize this laptop every boot
      ];
    };

  flake.modules.homeManager.mmck =
    { config, pkgs, ... }:
    let
      repo = "${config.home.homeDirectory}/repos/v-ictoosdd_volleypool_project_studentversie";
      appId = "com.companyname.mymediacontentkingdom.maui";

      androidSdk =
        ((pkgs.androidenv.override { licenseAccepted = true; }).composeAndroidPackages {
          platformVersions = [ "36" ];
          buildToolsVersions = [ "36.0.0" ];
          includeCmake = false;
        }).androidsdk;

      # The project sets UseMaui, so every target framework, including the plain net10.0
      # Linux desktop one, needs a MAUI workload; maui-android covers both launchers.
      # It lands user-local in ~/.dotnet because the SDK in the store is read-only.
      workload = ''
        export DOTNET_ROOT=${pkgs.dotnet-sdk_10}/share/dotnet
        # / (and so /tmp and ~/.local/share) is a small tmpfs; the workload packs are
        # several GB, so keep downloads and temp files on the persisted disk instead.
        export NUGET_HTTP_CACHE_PATH="$HOME/.nuget/http-cache"
        export TMPDIR="$HOME/.dotnet/tmp"
        rm -rf "$TMPDIR"
        mkdir -p "$TMPDIR"

        if ! dotnet workload list 2>/dev/null | grep '^maui-android' >/dev/null; then
          echo "Installing the maui-android workload (one time)…"
          dotnet workload install maui-android
        elif [[ ! -d $HOME/.dotnet/packs/Microsoft.Maui.Sdk ]]; then
          # An install can be recorded while its packs are missing (NETSDK1147 at build).
          echo "Repairing the maui-android workload…"
          dotnet workload repair
        fi

        # The binutils wrappers the Release AOT step runs (aarch64-linux-android-as, …) are
        # scripts with a #!/bin/bash shebang, which NixOS doesn't have. Point them at a real
        # bash; done every run since a workload update or repair brings fresh copies (and an
        # earlier run's bash may have been garbage-collected since).
        for f in "$HOME"/.dotnet/packs/Microsoft.Android.Sdk.Linux/*/tools/Linux/binutils/bin/*; do
          shebang=$(head -c 128 "$f" | tr -d '\0' | head -n 1)
          if [[ $shebang =~ ^\#!/[^\ ]*bin/bash && $shebang != "#!${pkgs.bash}/bin/bash"* ]]; then
            sed -i -E '1s|^#!/[^ ]*bin/bash|#!${pkgs.bash}/bin/bash|' "$f"
          fi
        done
      '';

      # Backend lifecycle shared by both launchers: up now, down on any exit
      # (app closed, build failed, Ctrl-C or terminal window closed).
      backend = ''
        cd ${repo}
        logdir="''${XDG_STATE_HOME:-$HOME/.local/state}/mmck"
        mkdir -p "$logdir"

        cleanup() {
          status=$?
          set +e
          echo "Stopping backend…"
          docker compose down >"$logdir/compose-down.log" 2>&1
          # Keep the window open on failure so the error can be read
          # (>= 128 means a signal, e.g. the window was closed: nothing to read then).
          if (( status != 0 && status < 128 )); then
            read -r -p "Failed (exit $status). Press Enter to close…"
          fi
        }
        trap cleanup EXIT
        trap 'exit 129' HUP
        trap 'exit 130' INT
        trap 'exit 143' TERM

        # Compose mounts volumes over the projects' bin/obj; any that don't exist yet the
        # (root) Docker daemon creates root-owned, and the host build can't write there.
        # Create them as us first, replacing empty root-owned ones left by earlier runs.
        for proj in */*.csproj; do
          for out in "$(dirname "$proj")"/{bin,obj}; do
            if [[ -d $out && ! -w $out ]]; then rmdir "$out"; fi
            mkdir -p "$out"
          done
        done

        echo "Starting backend…"
        docker compose up -d
      '';

      androidEnv = ''
        export ANDROID_HOME=${androidSdk}/libexec/android-sdk
        export JAVA_HOME=${pkgs.jdk17.home}
        export PATH="$ANDROID_HOME/platform-tools:$PATH"

        if [[ "$(adb get-state 2>/dev/null)" != device ]]; then
          echo "Connect your phone over USB with USB debugging on (and allow this computer)…"
          adb wait-for-usb-device
        fi
      '';

      androidSdkArgs = ''-p:AndroidSdkDirectory="$ANDROID_HOME" -p:JavaSdkDirectory="$JAVA_HOME" -p:AndroidSdkBuildToolsVersion=36.0.0'';

      # Production builds need no backend: appsettings.Production.json points at the
      # hosted API. A local Release build rewrites the MAUI packages.lock.json with only
      # the targets known here (see docs/deployment.md), so put it back if it was clean.
      production = ''
        cd ${repo}
        lockfile=MyMediaContentKingdom.Maui/packages.lock.json
        lockfile_clean=false
        if git diff --quiet -- "$lockfile"; then lockfile_clean=true; fi

        cleanup() {
          status=$?
          set +e
          if $lockfile_clean; then git checkout -- "$lockfile"; fi
          if (( status != 0 && status < 128 )); then
            read -r -p "Failed (exit $status). Press Enter to close…"
          fi
        }
        trap cleanup EXIT
        trap 'exit 129' HUP
        trap 'exit 130' INT
        trap 'exit 143' TERM
      '';

      desktop = pkgs.writeShellApplication {
        name = "mmck-desktop";
        runtimeInputs = [
          pkgs.docker
          pkgs.dotnet-sdk_10
        ];
        text = ''
          ${workload}
          ${backend}
          # shell.nix provides the GTK/X11/GStreamer libraries OpenMaui loads at runtime;
          # `dotnet run` only rebuilds when something changed.
          nix-shell --run 'dotnet run --project MyMediaContentKingdom.Maui -f net10.0'
        '';
      };

      android = pkgs.writeShellApplication {
        name = "mmck-android";
        runtimeInputs = [
          pkgs.docker
          pkgs.dotnet-sdk_10
        ];
        text = ''
          ${workload}
          ${androidEnv}
          ${backend}

          # Over USB the phone reaches the API and the S3 storage via adb reverse on localhost.
          adb reverse tcp:5243 tcp:5243
          adb reverse tcp:3900 tcp:3900
          cfg=MyMediaContentKingdom.Maui/Configuration/appsettings.local.json
          if [[ ! -e $cfg ]]; then
            printf '{\n  "Api": {\n    "BaseUrl": "http://localhost:5243"\n  }\n}\n' >"$cfg"
          elif ! grep -q 'localhost:5243' "$cfg"; then
            echo "Note: $cfg doesn't point at localhost:5243; the app may not reach the API over USB."
          fi

          # Builds if needed, installs and launches the app on the phone.
          dotnet build MyMediaContentKingdom.Maui -f net10.0-android -t:Run ${androidSdkArgs}

          for _ in $(seq 30); do
            adb shell pidof ${appId} >/dev/null 2>&1 && break
            sleep 1
          done
          echo "Running on the phone. Close the app (swipe it away in recents) to stop the backend."
          while adb shell pidof ${appId} >/dev/null 2>&1; do
            sleep 2
          done
        '';
      };

      desktopProduction = pkgs.writeShellApplication {
        name = "mmck-desktop-production";
        runtimeInputs = [
          pkgs.dotnet-sdk_10
          pkgs.git
        ];
        text = ''
          ${workload}
          ${production}
          nix-shell --run 'dotnet run --project MyMediaContentKingdom.Maui -f net10.0 -c Release'
        '';
      };

      androidProduction = pkgs.writeShellApplication {
        name = "mmck-android-production";
        runtimeInputs = [
          pkgs.dotnet-sdk_10
          pkgs.git
        ];
        text = ''
          ${workload}
          ${androidEnv}
          ${production}

          # An APK instead of the Release default (an AAB), so it can also be sideloaded.
          # Same debug signing key as the dev build, so it installs over that one.
          dotnet build MyMediaContentKingdom.Maui -f net10.0-android -c Release -t:Run \
            -p:AndroidPackageFormat=apk ${androidSdkArgs}

          echo "Installed and started on the phone. APK:"
          ls MyMediaContentKingdom.Maui/bin/Release/net10.0-android/*-Signed.apk
          read -r -p "Press Enter to close…"
        '';
      };

      # foot is the desktop's terminal (modules/desktop/gnome.nix).
      terminal = title: script: "${pkgs.foot}/bin/foot --title \"${title}\" ${script}";
    in
    {
      home.packages = [
        desktop
        android
        desktopProduction
        androidProduction
      ];

      xdg.desktopEntries = {
        mmck-desktop = {
          name = "MMCK (desktop)";
          comment = "Start the backend and run My Media Content Kingdom on this laptop";
          exec = terminal "MMCK (desktop)" "${desktop}/bin/mmck-desktop";
          icon = "video-display";
          categories = [ "Development" ];
        };
        mmck-android = {
          name = "MMCK (Android)";
          comment = "Start the backend and run My Media Content Kingdom on the USB-connected phone";
          exec = terminal "MMCK (Android)" "${android}/bin/mmck-android";
          icon = "phone";
          categories = [ "Development" ];
        };
        mmck-desktop-production = {
          name = "MMCK (desktop, production)";
          comment = "Build My Media Content Kingdom in Release and run it on this laptop against the production API";
          exec = terminal "MMCK (desktop, production)" "${desktopProduction}/bin/mmck-desktop-production";
          icon = "video-display";
          categories = [ "Development" ];
        };
        mmck-android-production = {
          name = "MMCK (Android, production)";
          comment = "Build My Media Content Kingdom in Release and install it on the USB-connected phone, against the production API";
          exec = terminal "MMCK (Android, production)" "${androidProduction}/bin/mmck-android-production";
          icon = "phone";
          categories = [ "Development" ];
        };
      };
    };
}
