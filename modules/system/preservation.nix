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
            # user avatars and last chosen session for GDM
            "/var/lib/AccountsService"
          ];

          users.${username} = {
            commonMountOptions = [ "x-gvfs-hide" ];
            directories = [
              "Desktop"
              "Documents"
              "Downloads"
              "Music"
              "Pictures"
              "Videos"
              "repos"
              flakeDir # this configuration

              # secrets
              {
                directory = ".ssh";
                mode = "0700";
              }
              {
                directory = ".local/share/keyrings";
                mode = "0700";
              }

              # GNOME settings (dconf) and online accounts
              ".config/dconf"
              ".config/goa-1.0"
              ".local/state/wireplumber"

              # programs
              ".config/librewolf"
              ".claude"
              ".config/glab-cli"
              ".local/share/fish"
              ".local/state/nvim"
              ".config/supersonic"
              ".config/discord"
              ".config/Claude" # Claude Desktop login, settings and MCP config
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
