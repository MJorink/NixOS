{ config, ... }:
let
  inherit (config.my) username;
in
{
  flake.modules.nixos.mmck =
    { pkgs, ... }:
    {
      programs.nix-ld = {
        enable = true;
        libraries = with pkgs; [
          stdenv.cc.cc.lib
          zlib
        ];
      };

      preservation.preserveAt."/persistent".users.${username}.directories = [
        ".dotnet"
        ".nuget"
        ".android"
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

      workload = ''
        export DOTNET_ROOT=${pkgs.dotnet-sdk_10}/share/dotnet
        export NUGET_HTTP_CACHE_PATH="$HOME/.nuget/http-cache"
        export TMPDIR="$HOME/.dotnet/tmp"
        rm -rf "$TMPDIR"
        mkdir -p "$TMPDIR"

        if ! dotnet workload list 2>/dev/null | grep '^maui-android' >/dev/null; then
          echo "Installing the maui-android workload (one time)…"
          dotnet workload install maui-android
        elif [[ ! -d $HOME/.dotnet/packs/Microsoft.Maui.Sdk ]]; then
          echo "Repairing the maui-android workload…"
          dotnet workload repair
        fi

        for f in "$HOME"/.dotnet/packs/Microsoft.Android.Sdk.Linux/*/tools/Linux/binutils/bin/*; do
          shebang=$(head -c 128 "$f" | tr -d '\0' | head -n 1)
          if [[ $shebang =~ ^\#!/[^\ ]*bin/bash && $shebang != "#!${pkgs.bash}/bin/bash"* ]]; then
            sed -i -E '1s|^#!/[^ ]*bin/bash|#!${pkgs.bash}/bin/bash|' "$f"
          fi
        done
      '';

      backend = ''
        cd ${repo}
        logdir="''${XDG_STATE_HOME:-$HOME/.local/state}/mmck"
        mkdir -p "$logdir"

        cleanup() {
          status=$?
          set +e
          echo "Stopping backend…"
          docker compose down >"$logdir/compose-down.log" 2>&1
          if (( status != 0 && status < 128 )); then
            read -r -p "Failed (exit $status). Press Enter to close…"
          fi
        }
        trap cleanup EXIT
        trap 'exit 129' HUP
        trap 'exit 130' INT
        trap 'exit 143' TERM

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

          adb reverse tcp:5243 tcp:5243
          adb reverse tcp:3900 tcp:3900
          cfg=MyMediaContentKingdom.Maui/Configuration/appsettings.local.json
          if [[ ! -e $cfg ]]; then
            printf '{\n  "Api": {\n    "BaseUrl": "http://localhost:5243"\n  }\n}\n' >"$cfg"
          elif ! grep -q 'localhost:5243' "$cfg"; then
            echo "Note: $cfg doesn't point at localhost:5243; the app may not reach the API over USB."
          fi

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

          dotnet build MyMediaContentKingdom.Maui -f net10.0-android -c Release -t:Run \
            -p:AndroidPackageFormat=apk ${androidSdkArgs}

          echo "Installed and started on the phone. APK:"
          ls MyMediaContentKingdom.Maui/bin/Release/net10.0-android/*-Signed.apk
          read -r -p "Press Enter to close…"
        '';
      };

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
