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
      home-manager

      # desktop
      gnome
      audio

      # programs
      fish
      nh
      dev
      claude-code
      dotnet
      clipboard
      docker
      mmck
      epic-games
      mangohud
      steam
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
        spotify
        mmck
        epic-games
      ];

      # When docked, the built-in panel sits left of the LG UltraGear, which is
      # primary and uses VRR. Home is wiped on boot, so the monitors.xml the
      # Settings app writes would not survive a reboot.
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
