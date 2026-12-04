{ inputs, config, ... }:
let
  inherit (config.flake.modules) nixos homeManager;
  inherit (config.my) username;
in
{
  flake.nixosConfigurations.victus = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.victus ];
  };

  flake.modules.nixos.victus = {
    imports = with nixos; [
      # hardware & disk
      victus-hardware
      victus-disko

      # system
      base
      boot
      cachyos-eac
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
      epic-games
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
        epic-games
      ];

      # The LG UltraGear is primary when docked (GNOME picks the built-in
      # panel). Home is wiped on boot, so the monitors.xml the Settings app
      # writes would not survive a reboot.
      xdg.configFile."monitors.xml" = {
        source = ./monitors.xml;
        force = true;
      };
    };

    networking.hostName = "victus";
    nixpkgs.hostPlatform = "x86_64-linux";
    system.stateVersion = "26.11";
  };
}
