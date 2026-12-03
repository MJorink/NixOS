# CachyOS's linux-cachyos-eac kernel, for games protected by Easy Anti-Cheat Linux v2.
#
# EAC only accepts a boot chain that carries CachyOS's signature alone, so nothing
# here is rebuilt or re-signed: the kernel, its modules (NVIDIA included) and
# systemd-boot are CachyOS's own binaries, repackaged by xddxdd/nix-cachyos-kernel.
# The firmware needs Secure Boot on with the "CachyOS EAC CA" in its db, TPM 2.0
# and VT-d (IOMMU). Run `sudo cachyos-eac-check` to see whether the boot qualifies.
#
# Consequences: no out-of-tree modules other than the CachyOS-built ones (no
# DKMS-style extraModulePackages, no ZFS from nixpkgs), no kernel patches, no
# hibernation (lockdown) and no kexec.
{ inputs, ... }:
{
  flake.modules.nixos.cachyos-eac =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      eac = pkgs.cachyosKernels;
      esp = config.boot.loader.efi.efiSysMountPoint;
      signedSystemdBoot = "${eac.systemd-boot-cachyos-signed}/systemd-bootx64.efi";

      caPem = pkgs.runCommand "cachyos-eac-ca.crt" { nativeBuildInputs = [ pkgs.openssl ]; } ''
        openssl x509 -inform der -in ${eac.cachyos-eac-signing-key}/cachyos-eac-ca.der -out $out
      '';

      # The userspace driver has to be the exact version CachyOS built its signed
      # nvidia-open module for (pacman -Qi linux-cachyos-eac-nvidia-open on CachyOS).
      # Bump it together with the kernel.
      nvidiaVersion = "620.85.02";
      nvidia =
        ((pkgs.linuxPackagesFor eac.linux-cachyos-eac).nvidiaPackages.mkDriver {
          version = nvidiaVersion;
          sha256_64bit = "sha256-fk2KHmkMo9S5vVZQ0ZRQuGTvlw600Kizp038uEOV5TQ=";
          # Never fetched: `open` is replaced by CachyOS's signed module below. Setting
          # it makes the derivation extract the GSP firmware the open module needs.
          openSha256 = lib.fakeHash;
          useSettings = false;
          usePersistenced = false;
        }).overrideAttrs
          (old: {
            passthru = old.passthru // {
              # (upstream labels it with nixpkgs' 580 version; the files are CachyOS's)
              open = eac.linuxPackages-cachyos-eac.nvidiaPackages.legacy_580.open.overrideAttrs {
                version = nvidiaVersion;
                __intentionallyOverridingVersion = true;
              };
            };
          });

      check = pkgs.writeShellApplication {
        name = "cachyos-eac-check";
        runtimeInputs = with pkgs; [
          sbsigntool
          gnugrep
          coreutils
        ];
        text = ''
          status=0
          ok() { printf '\e[32mok\e[0m   %s\n' "$*"; }
          bad() { printf '\e[31mFAIL\e[0m %s\n' "$*"; status=1; }

          # exactly one signature, and it is CachyOS's
          signed() {
            [ -r "$1" ] || { bad "$2: cannot read $1 (run as root)"; return; }
            if sbverify --cert ${caPem} "$1" >/dev/null 2>&1 &&
              [ "$(sbverify --list "$1" 2>/dev/null | grep -c '^signature [0-9]')" = 1 ]; then
              ok "$2 is signed by the CachyOS EAC CA only"
            else
              bad "$2 ($1) is not signed by the CachyOS EAC CA alone"
            fi
          }

          # expect <ok message> <fail message> <command...>
          expect() {
            local good=$1 fail=$2
            shift 2
            if "$@" >/dev/null 2>&1; then ok "$good"; else bad "$fail"; fi
          }

          sb=$(od -An -t u1 -j4 -N1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>/dev/null | tr -d ' ')
          expect "Secure Boot is on" "Secure Boot is off" test "$sb" = 1
          expect "TPM present" "no TPM" test -e /sys/class/tpm/tpm0

          signed ${esp}/EFI/systemd/systemd-bootx64.efi "systemd-boot"
          signed ${esp}/EFI/BOOT/BOOTX64.EFI "fallback loader"
          signed /run/booted-system/kernel "running kernel"

          expect "lockdown=integrity" "lockdown is not integrity" grep -q '\[integrity\]' /sys/kernel/security/lockdown
          expect "BPF LSM active" "BPF LSM inactive" grep -q bpf /sys/kernel/security/lsm
          expect "kexec disabled" "kexec enabled" grep -qx 1 /proc/sys/kernel/kexec_load_disabled
          expect "IOMMU on" "IOMMU off (enable VT-d in the firmware)" test -n "$(ls -A /sys/class/iommu 2>/dev/null)"
          exit "$status"
        '';
      };
    in
    {
      nixpkgs.overlays = [ inputs.nix-cachyos-kernel.overlays.default ];

      boot.kernelPackages = eac.linuxPackages-cachyos-eac;
      boot.kernelParams = [
        "lockdown=integrity"
        "iommu.passthrough=0"
        "intel_iommu=on"
        "module.sig_enforce=1"
        "sysctl.kernel.kexec_load_disabled=1"
      ];
      # Becomes lsm=landlock,lockdown,yama,integrity,bpf
      security.lsm = lib.mkForce [
        "landlock"
        "lockdown"
        "yama"
        "integrity"
        "bpf"
      ];
      boot.kernel.sysctl."kernel.kexec_load_disabled" = 1;

      # bootctl installs nixpkgs' unsigned systemd-boot; put CachyOS's signed build
      # (same systemd version, 262.2) in its place after every install. The kernel
      # needs nothing: systemd-boot copies it to the ESP byte for byte.
      boot.loader.systemd-boot.extraInstallCommands = ''
        ${pkgs.coreutils}/bin/install -m 0644 ${signedSystemdBoot} ${esp}/EFI/systemd/systemd-bootx64.efi
        ${pkgs.coreutils}/bin/install -m 0644 ${signedSystemdBoot} ${esp}/EFI/BOOT/BOOTX64.EFI
      '';

      hardware.nvidia = {
        package = lib.mkDefault nvidia;
        open = lib.mkDefault true;
        nvidiaSettings = lib.mkDefault false;
      };

      environment.systemPackages = [ check ];

      assertions = [
        {
          assertion = config.boot.loader.systemd-boot.enable;
          message = "cachyos-eac boots through CachyOS's signed systemd-boot.";
        }
        {
          assertion = !(config.boot.supportedFilesystems.zfs or false);
          message = "cachyos-eac cannot load nixpkgs' ZFS module (module.sig_enforce=1).";
        }
      ];
    };
}
