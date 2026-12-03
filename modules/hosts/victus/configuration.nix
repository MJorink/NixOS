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
    };

    networking.hostName = "victus";
    nixpkgs.hostPlatform = "x86_64-linux";
    system.stateVersion = "26.11";
  };
}
