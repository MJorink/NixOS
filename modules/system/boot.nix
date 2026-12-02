{
  flake.modules.nixos.boot =
    { pkgs, ... }:
    {
      boot.loader.systemd-boot = {
        enable = true;
        configurationLimit = 10;
      };
      boot.loader.efi.canTouchEfiVariables = true;

      # (preservation needs the systemd initrd, which is the only initrd nixpkgs has now.)

      boot.kernelPackages = pkgs.linuxPackages_latest;
    };
}
