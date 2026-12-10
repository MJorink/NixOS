# HP Victus 15-fa1xxx: i7-13620H (Raptor Lake) with UHD Graphics and an RTX 4060 Laptop GPU.
{ inputs, ... }:
{
  flake.modules.nixos.victus-hardware =
    { lib, pkgs, ... }:
    let
      # The USB-C port (and so the external monitor) hangs off the iGPU, so every
      # frame the dGPU renders is copied to it and composited there. Left to itself
      # the iGPU sleeps between frames and wakes at a low clock, which shows as
      # stutter at 165 Hz. While an external display is connected, keep its minimum
      # clock at the maximum; on the built-in panel alone it idles down as usual.
      igpuClock = pkgs.writeShellScript "igpu-dock-clock" ''
        card=/sys/class/drm/$1
        [ -w "$card/gt_min_freq_mhz" ] || exit 0
        min=$(<"$card/gt_RPn_freq_mhz")
        for c in "$card/$1"-*; do
          case $c in *-eDP-*) continue ;; esac
          if [ "$(<"$c/status")" = connected ]; then
            min=$(<"$card/gt_RP0_freq_mhz")
            break
          fi
        done
        echo "$min" >"$card/gt_min_freq_mhz"
      '';
    in
    {
      # On boot and on every hotplug (a "change" event on the card).
      services.udev.extraRules = ''
        ACTION=="add|change", SUBSYSTEM=="drm", KERNEL=="card[0-9]", DRIVERS=="i915", RUN+="${igpuClock} %k"
      '';

      imports = with inputs.nixos-hardware.nixosModules; [
        common-cpu-intel
        common-gpu-nvidia # PRIME offload, `nvidia-offload`
        common-pc-laptop
        common-pc-laptop-ssd
      ];

      boot.initrd.availableKernelModules = [
        "xhci_pci"
        "thunderbolt"
        "nvme"
        "usb_storage"
        "sd_mod"
        "rtsx_pci_sdmmc"
      ];
      boot.kernelModules = [ "kvm-intel" ];

      hardware.enableRedistributableFirmware = true;
      hardware.cpu.intel.updateMicrocode = true;
      hardware.graphics.enable = true;
      # VA-API on the iGPU through the modern iHD driver (intel-media-driver).
      environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";

      # The driver version is pinned in the cachyos-eac module, to match the
      # CachyOS-signed open kernel module.
      hardware.nvidia = {
        modesetting.enable = true;
        # Powers the dGPU down when nothing runs on it (RTD3, Turing and newer).
        powerManagement.enable = true;
        powerManagement.finegrained = true;
        prime = {
          intelBusId = "PCI:0@0:2:0";
          nvidiaBusId = "PCI:1@0:0:0";
        };
      };

      # GNOME brings power-profiles-daemon; keep TLP out so they don't fight.
      services.tlp.enable = lib.mkForce false;
      services.fstrim.enable = true;
      services.thermald.enable = true;

      zramSwap.enable = true;
    };
}
