{
  flake.modules.nixos.gnome =
    { pkgs, ... }:
    {
      services.displayManager.gdm.enable = true;
      services.desktopManager.gnome.enable = true;

      hardware.bluetooth.enable = true;

      # Ubuntu ships Ptyxis as its terminal and no GNOME tour/web/mail apps.
      environment.gnome.excludePackages = with pkgs; [
        gnome-tour
        gnome-console
        epiphany
        geary
      ];

      environment.systemPackages = with pkgs; [
        ptyxis
        gnome-tweaks
        yaru-theme
        gnomeExtensions.dash-to-dock
        gnomeExtensions.appindicator
        gnomeExtensions.desktop-icons-ng-ding
        gnomeExtensions.pop-shell
        gnome-shell-extensions
      ];

      fonts.packages = with pkgs; [
        ubuntu-sans
        ubuntu-sans-mono
      ];
      fonts.fontconfig.defaultFonts = {
        sansSerif = [ "Ubuntu Sans" ];
        monospace = [ "Ubuntu Sans Mono" ];
      };
    };

  flake.modules.homeManager.gnome =
    { lib, pkgs, ... }:
    let
      workspaces = map toString (lib.range 1 9);

      # Ubuntu's own wallpaper package; warty-final-ubuntu.png is the colored 26.04
      # default (the Resolute_Raccoon_* files are its gray light/dimmed variants).
      ubuntu-wallpapers = pkgs.stdenvNoCC.mkDerivation {
        pname = "ubuntu-wallpapers";
        version = "26.04.2";
        dontConfigure = true;
        dontBuild = true;
        src = pkgs.fetchurl {
          url = "https://mirrors.kernel.org/ubuntu/pool/main/u/ubuntu-wallpapers/ubuntu-wallpapers_26.04.2.orig.tar.gz";
          hash = "sha256-aSj8wQG+kt8XjcDFzwdziq83ahAmvWkwF7IOs1ZpQRo=";
        };
        installPhase = ''
          install -Dm644 warty-final-ubuntu.png $out/share/backgrounds/ubuntu.png
        '';
      };
      wallpaper = "${ubuntu-wallpapers}/share/backgrounds";
    in
    {
      dconf.settings = {
        "org/gnome/shell" = {
          disable-user-extensions = false;
          enabled-extensions = [
            "dash-to-dock@micxgx.gmail.com"
            "appindicatorsupport@rgcjonas.gmail.com"
            "ding@rastersoft.com"
            "pop-shell@system76.com"
            "user-theme@gnome-shell-extensions.gcampax.github.com"
            "system-monitor@gnome-shell-extensions.gcampax.github.com"
          ];
          favorite-apps = [
            "librewolf.desktop"
            "org.gnome.Nautilus.desktop"
            "org.gnome.Ptyxis.desktop"
          ];
        };

        "org/gnome/shell/extensions/user-theme".name = "Yaru-dark";

        # CPU and memory usage in the top bar.
        "org/gnome/shell/extensions/system-monitor" = {
          show-cpu = true;
          show-memory = true;
          show-swap = false;
          show-upload = false;
          show-download = false;
        };

        "org/gnome/desktop/interface" = {
          gtk-theme = "Yaru-dark";
          icon-theme = "Yaru";
          cursor-theme = "Yaru";
          accent-color = "orange";
          color-scheme = "prefer-dark";
          font-name = "Ubuntu Sans 11";
          document-font-name = "Sans 11";
          monospace-font-name = "Ubuntu Sans Mono 13";
          enable-hot-corners = false;
          show-battery-percentage = true;
        };

        "org/gnome/desktop/wm/preferences" = {
          button-layout = "appmenu:minimize,maximize,close";
          titlebar-font = "Ubuntu Sans Bold 11";
          num-workspaces = builtins.length workspaces;
        };

        "org/gnome/desktop/sound".theme-name = "Yaru";

        "org/gnome/desktop/background" = {
          picture-uri = "file://${wallpaper}/ubuntu.png";
          picture-uri-dark = "file://${wallpaper}/ubuntu.png";
          picture-options = "zoom";
          primary-color = "#2c001e";
        };
        "org/gnome/desktop/screensaver" = {
          picture-uri = "file://${wallpaper}/ubuntu.png";
          primary-color = "#2c001e";
        };

        "org/gnome/desktop/peripherals/touchpad" = {
          tap-to-click = true;
          natural-scroll = false;
        };
        "org/gnome/desktop/peripherals/mouse".accel-profile = "flat";

        # Ubuntu Dock defaults: fixed panel on the left, full height, 48px icons.
        "org/gnome/shell/extensions/dash-to-dock" = {
          dock-position = "LEFT";
          dock-fixed = true;
          extend-height = true;
          dash-max-icon-size = 48;
          custom-theme-shrink = true;
          show-trash = true;
          show-mounts = true;
          show-mounts-only-mounted = true;
          show-apps-always-in-the-edge = true;
          click-action = "focus-or-appspread";
          disable-overview-on-startup = true;
          hot-keys = false; # its Super+N app hotkeys would shadow the workspace keys
        };

        # Desktop icons in the bottom-right like Ubuntu, with Home and Trash on the desktop.
        "org/gnome/shell/extensions/ding" = {
          start-corner = "bottom-right";
          show-home = true;
          show-trash = true;
          show-volumes = true;
        };

        "org/gnome/shell/extensions/pop-shell" = {
          tile-by-default = true;
          active-hint = true;
          hint-color-rgba = "rgba(233, 84, 32, 1)"; # Yaru orange
          active-hint-border-radius = lib.hm.gvariant.mkUint32 18;
          mouse-cursor-follows-active-window = false;

          # hjkl only; leave Super+arrows to GNOME.
          focus-left = [ "<Super>h" ];
          focus-down = [ "<Super>j" ];
          focus-up = [ "<Super>k" ];
          focus-right = [ "<Super>l" ];

          tile-move-left-global = [ "<Ctrl><Super>h" ];
          tile-move-down-global = [ "<Ctrl><Super>j" ];
          tile-move-up-global = [ "<Ctrl><Super>k" ];
          tile-move-right-global = [ "<Ctrl><Super>l" ];

          # was Super+Return, which now opens the terminal
          tile-enter = [ ];

          # keep Super+S for GNOME's quick settings
          toggle-stacking-global = [ ];
        };

        # Close terminal tabs/windows without asking about running processes.
        "org/gnome/Ptyxis" = {
          prompt-on-close = false;
          # Always start in ~: don't reopen the last session's tabs and directories.
          restore-session = false;
          # Pin the profile UUID so its settings below can be declared.
          default-profile-uuid = "faf8d8edb1f066dd34e3291c6b115b5f";
          profile-uuids = [ "faf8d8edb1f066dd34e3291c6b115b5f" ];
        };
        # New tabs/windows don't inherit the current tab's directory.
        "org/gnome/Ptyxis/Profiles/faf8d8edb1f066dd34e3291c6b115b5f".preserve-directory = "never";

        # GNOME's own snapping fights the tiler.
        "org/gnome/mutter".edge-tiling = false;

        # Super alone no longer opens the Activities overview; Super+Space does.
        "org/gnome/mutter".overlay-key = "";
        # GNOME's Super+N "open Nth dock app" is dropped for the workspace keys.
        "org/gnome/shell/keybindings" = {
          toggle-overview = [ "<Super>space" ];
          # The screenshot UI opens in area-selection mode.
          show-screenshot-ui = [
            "Print"
            "<Shift><Super>s"
          ];
        }
        // lib.genAttrs (map (n: "switch-to-application-${n}") workspaces) (_: [ ]);
        "org/gnome/desktop/wm/keybindings" = {
          switch-input-source = [ "XF86Keyboard" ];
          switch-input-source-backward = [ "<Shift>XF86Keyboard" ];
          minimize = [ ]; # was Super+H
          close = [
            "<Super>q"
            "<Alt>F4"
          ];
        }
        # Super+N goes to workspace N, Super+Shift+N takes the focused window along.
        // lib.mergeAttrsList (
          map (n: {
            "switch-to-workspace-${n}" = [ "<Super>${n}" ];
            "move-to-workspace-${n}" = [ "<Super><Shift>${n}" ];
          }) workspaces
        );

        # Fixed workspaces so Super+N always has somewhere to go.
        "org/gnome/mutter".dynamic-workspaces = false;
        "org/gnome/settings-daemon/plugins/media-keys" = {
          screensaver = [ "<Control><Alt>l" ]; # Lock was Super+L
          home = [ "<Super>e" ]; # file manager in ~
          www = [ "<Super>b" ]; # default browser (LibreWolf)
          custom-keybindings = [
            "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal/"
          ];
        };
        "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal" = {
          name = "Terminal";
          command = "ptyxis --new-window";
          binding = "<Super>Return";
        };
      };
    };
}
