{ inputs, ... }:
{
  flake.modules.nixos.x270-hardware =
    { lib, ... }:
    {
      imports = [ inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x270 ];

      boot.initrd.availableKernelModules = [
        "xhci_pci"
        "nvme"
        "usb_storage"
        "sd_mod"
        "rtsx_pci_sdmmc"
      ];
      boot.kernelModules = [ "kvm-intel" ];

      hardware.enableRedistributableFirmware = true;
      hardware.cpu.intel.updateMicrocode = true;
      hardware.graphics.enable = true;
      # Pin VA-API to the modern iHD driver (intel-media-driver) for Kaby Lake.
      environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";

      # GNOME brings power-profiles-daemon; keep TLP out so they don't fight.
      services.tlp.enable = lib.mkForce false;
      services.fstrim.enable = true;
      services.thermald.enable = true;

      zramSwap.enable = true;
    };
}
