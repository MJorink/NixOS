{ inputs, config, ... }:
let
  inherit (config.flake.modules) nixos homeManager;
  inherit (config.my) username;
in
{
  flake.nixosConfigurations.x270 = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.x270 ];
  };

  flake.modules.nixos.x270 = {
    imports = with nixos; [
      # hardware & disk
      x270-hardware
      x270-disko

      # system
      base
      boot
      users
      preservation
      eduroam
      home-manager

      # desktop
      gnome
      audio

      # programs
      fish
      nh
      dev
      claude-code
      claude-desktop
      dotnet
      clipboard
      docker
      mmck
    ];

    home-manager.users.${username} = {
      imports = with homeManager; [
        base
        gnome
        fish
        git
        neovim
        librewolf
        supersonic
        discord
        mmck
      ];

      # The panel at 100% (GNOME picks 125% for it). Home is wiped on boot, so
      # the monitors.xml the Settings app writes would not survive a reboot.
      xdg.configFile."monitors.xml" = {
        source = ./monitors.xml;
        force = true;
      };
    };

    networking.hostName = "x270";
    nixpkgs.hostPlatform = "x86_64-linux";
    system.stateVersion = "26.11";
  };
}
