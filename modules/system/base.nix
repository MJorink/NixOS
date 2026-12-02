{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        trusted-users = [ "@wheel" ];
        auto-optimise-store = true;
      };
      nixpkgs.config.allowUnfree = true;

      networking.networkmanager.enable = true;

      time.timeZone = "Europe/Amsterdam";
      i18n.defaultLocale = "en_US.UTF-8";
      console.keyMap = "us";

      # / is a fresh tmpfs every boot, so sudo would lecture every time.
      security.sudo.extraConfig = "Defaults lecture=never";

      environment.systemPackages = with pkgs; [
        git
        curl
        wget
        file
        unzip
        ripgrep
        fd
      ];
    };

  flake.modules.homeManager.base = {
    home.stateVersion = "26.11";
    programs.home-manager.enable = true;

    xdg.enable = true;
    xdg.mimeApps.enable = true;
    xdg.userDirs = {
      enable = true;
      createDirectories = true;
    };
  };
}
