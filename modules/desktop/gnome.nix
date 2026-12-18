{
  flake.modules.nixos.gnome =
    { lib, pkgs, ... }:
    let
      # gsd-power blanks the screen 30 s after it is locked, a hard-coded timeout
      # that no setting reaches; this copy never sets up that blank.
      gsdNoLockBlank = pkgs.gnome-settings-daemon.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace plugins/power/gsd-power-manager.c --replace-fail \
            "manager->idle_blank_id = gnome_idle_monitor_add_idle_watch" \
            "if (FALSE) manager->idle_blank_id = gnome_idle_monitor_add_idle_watch"
        '';
      });
    in
    {
      services.displayManager.gdm.enable = true;
      services.desktopManager.gnome.enable = true;

      # The screens never go dark: not when locked (the patched gsd-power, run
      # only for this service so nothing else rebuilds against it), and not on
      # the login screen (no suspend, no idle blank). The session's own idle
      # settings are in the home-manager dconf below.
      systemd.user.services."org.gnome.SettingsDaemon.Power" = {
        overrideStrategy = "asDropin";
        serviceConfig.ExecStart = [
          ""
          "${gsdNoLockBlank}/libexec/gsd-power"
        ];
      };
      services.displayManager.gdm.autoSuspend = false;
      programs.dconf.profiles.gdm.databases = lib.mkBefore [
        { settings."org/gnome/desktop/session".idle-delay = lib.gvariant.mkUint32 0; }
      ];

      hardware.bluetooth.enable = true;

      # No GNOME tour/web/mail apps, and foot (home-manager below) instead of Console.
      environment.gnome.excludePackages = with pkgs; [
        gnome-tour
        gnome-console
        epiphany
        geary
      ];

      # Nautilus' "Open in Terminal" and other xdg-terminal-exec users get foot.
      xdg.terminal-exec = {
        enable = true;
        settings.GNOME = [ "foot.desktop" ];
      };

      environment.systemPackages = with pkgs; [
        gnome-tweaks
        yaru-theme
        gnomeExtensions.dash-to-dock
        gnomeExtensions.appindicator
        # gnomeExtensions.desktop-icons-ng-ding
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

      # A new window always starts in ~, like Ptyxis with preserve-directory=never
      # (foot's own spawn-terminal follows the shell's cwd).
      newTerminal = pkgs.writeShellScript "foot-new-window" ''
        cat >/dev/null
        cd ~
        exec ${pkgs.util-linux}/bin/setsid -f ${pkgs.foot}/bin/foot >/dev/null 2>&1
      '';
    in
    {
      # foot, dressed as the Ptyxis it replaced: Ptyxis' default "GNOME" palette
      # (dark variant), its padding, and an Adwaita-dark header bar.
      programs.foot = {
        enable = true;
        settings = {
          main = {
            font = "Ubuntu Sans Mono:size=13"; # GNOME's monospace font
            pad = "6x7x6x3"; # right x top x left x bottom, as Ptyxis pads VTE
          };
          scrollback.lines = 10000;
          cursor = {
            style = "block";
            blink = "yes";
            blink-rate = 600; # half of GNOME's 1200 ms cursor-blink-time
          };
          bell = {
            system = "yes";
            visual = "yes";
          };
          colors-dark = {
            foreground = "ffffff";
            background = "1c1c1f";
            cursor = "1c1c1f ffffff";
            regular0 = "241f31";
            regular1 = "c01c28";
            regular2 = "2ec27e";
            regular3 = "f5c211";
            regular4 = "1e78e4";
            regular5 = "9841bb";
            regular6 = "0ab9dc";
            regular7 = "c0bfbc";
            bright0 = "5e5c64";
            bright1 = "ed333b";
            bright2 = "57e389";
            bright3 = "f8e45c";
            bright4 = "51a1ff";
            bright5 = "c061cb";
            bright6 = "4fd2fd";
            bright7 = "f6f5f4";
          };
          # Mutter has no server-side decorations, so foot draws its own titlebar.
          csd = {
            size = 46;
            font = "Ubuntu Sans:weight=bold";
            color = "ff2e2e32";
            button-width = 40;
            button-color = "ffffffff";
            button-minimize-color = "ff2e2e32";
            button-maximize-color = "ff2e2e32";
            button-close-color = "ff2e2e32";
          };
          key-bindings.spawn-terminal = "none";
          # Ctrl+Shift+N (new window) and Ctrl+Shift+T (new tab in Ptyxis) open a window in ~.
          key-bindings.pipe-visible = "[${newTerminal}] Control+Shift+n Control+Shift+t";
        };
      };

      # Show foot as "Terminal" with Ptyxis' Yaru icon, and hide its client/server entries.
      xdg.desktopEntries = {
        foot = {
          name = "Terminal";
          genericName = "Terminal";
          comment = "Use the command line";
          exec = "foot";
          icon = "org.gnome.Ptyxis";
          terminal = false;
          categories = [
            "System"
            "TerminalEmulator"
          ];
          settings = {
            Keywords = "shell;prompt;command;commandline;cmd;";
            StartupWMClass = "foot";
          };
        };
        footclient = {
          name = "Foot Client";
          exec = "footclient";
          noDisplay = true;
        };
        foot-server = {
          name = "Foot Server";
          exec = "foot --server";
          noDisplay = true;
        };
      };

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
            "foot.desktop"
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

        # Never blank, dim or suspend on idle (so it never auto-locks either);
        # the blank while locked is patched out in the NixOS module above.
        "org/gnome/desktop/session".idle-delay = lib.hm.gvariant.mkUint32 0;
        "org/gnome/settings-daemon/plugins/power" = {
          idle-dim = false;
          sleep-inactive-ac-type = "nothing";
          sleep-inactive-battery-type = "nothing";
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
        # "org/gnome/shell/extensions/ding" = {
        #   start-corner = "bottom-right";
        #   show-home = true;
        #   show-trash = true;
        #   show-volumes = true;
        # };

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
          command = "foot";
          binding = "<Super>Return";
        };
      };
    };
}
