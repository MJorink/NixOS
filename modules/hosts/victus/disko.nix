{ inputs, ... }:
{
  flake.modules.nixos.victus-disko = {
    imports = [ inputs.disko.nixosModules.disko ];

    disko.devices = {
      nodev."/" = {
        fsType = "tmpfs";
        mountOptions = [
          "size=4G"
          "mode=755"
        ];
      };

      disk.main = {
        type = "disk";
        device = "/dev/nvme0n1";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              # Every generation copies the kernel and initrd onto the ESP.
              size = "2G";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            root = {
              size = "100%";
              content = {
                type = "btrfs";
                extraArgs = [ "-f" ];
                subvolumes =
                  let
                    opts = [
                      "compress=zstd"
                      "noatime"
                    ];
                  in
                  {
                    "@nix" = {
                      mountpoint = "/nix";
                      mountOptions = opts;
                    };
                    "@persistent" = {
                      mountpoint = "/persistent";
                      mountOptions = opts;
                    };
                  };
              };
            };
          };
        };
      };
    };

    fileSystems."/persistent".neededForBoot = true;
  };
}
