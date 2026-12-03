# HP Victus 15-fa1xxx: i7-13620H (Raptor Lake) with UHD Graphics and an RTX 4060 Laptop GPU.
{ inputs, ... }:
{
  flake.modules.nixos.victus-hardware =
    { lib, ... }:
    {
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
