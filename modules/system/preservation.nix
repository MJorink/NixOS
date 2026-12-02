{ inputs, config, ... }:
let
  inherit (config.my) username flakeDir;
in
{
  flake.modules.nixos.preservation =
    { lib, ... }:
    {
      imports = [ inputs.preservation.nixosModules.default ];

      preservation = {
        enable = true;

        preserveAt."/persistent" = {
          files = [
            # install.sh creates it, so the id is stable from the first boot on
            {
              file = "/etc/machine-id";
              inInitrd = true;
            }
            {
              file = "/var/lib/systemd/random-seed";
              how = "symlink";
              inInitrd = true;
              configureParent = true;
            }
          ];

          directories = [
            # users/groups uid/gid bookkeeping
            {
              directory = "/var/lib/nixos";
              inInitrd = true;
            }
            "/var/log"
            "/var/lib/systemd/timers"
            "/var/lib/systemd/backlight"
            "/var/lib/systemd/rfkill"
            # wifi networks & bluetooth pairings
            {
              directory = "/etc/NetworkManager/system-connections";
              mode = "0700";
            }
            "/var/lib/NetworkManager"
            {
              directory = "/var/lib/bluetooth";
              mode = "0700";
            }
            "/var/lib/power-profiles-daemon"
            # look and memory of the yami login screen
            "/var/lib/yami-greet"
          ];

          users.${username} = {
            commonMountOptions = [ "x-gvfs-hide" ];
            directories = [
              # your files
              "Desktop"
              "Documents"
              "Downloads"
              "Music"
              "Pictures"
              "Videos"
              "Projects"
              flakeDir # this configuration (~/NixOS)

              # secrets
              {
                directory = ".ssh";
                mode = "0700";
              }
              {
                directory = ".local/share/keyrings";
                mode = "0700";
              }

              # yami: settings, palette, niri config it writes, recoloured app configs
              ".config/yami"
              ".local/state/yami"
              ".config/niri"
              ".config/xdg-desktop-portal"
              ".config/kitty"
              ".config/qt6ct"
              ".config/gtk-3.0"
              ".config/gtk-4.0"
              ".config/nvim/colors"
              ".local/state/wireplumber"

              # programs
              ".librewolf" # profile (also recoloured by yami)
              ".claude" # CLAUDE_CONFIG_DIR, also holds .claude.json
              ".config/glab-cli"
              ".local/share/fish" # history
              ".local/state/nvim" # undo, shada
              ".cache/cliphist" # clipboard history
              ".config/supersonic" # server login, settings
            ];
          };
        };
      };

      # Intermediate directories that preservation would otherwise create as root.
      systemd.tmpfiles.settings.preservation =
        lib.genAttrs
          (map (d: "/home/${username}/${d}") [
            ".config"
            ".config/nvim"
            ".local"
            ".local/share"
            ".local/state"
            ".cache"
          ])
          (_: {
            d = {
              user = username;
              group = "users";
              mode = "0755";
            };
          });

      # machine-id is persisted, nothing to commit.
      systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];
    };
}
