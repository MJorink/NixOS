{
  flake.modules.nixos.clipboard =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        wl-clipboard
        wl-clip-persist
        cliphist
      ];
    };

  flake.modules.homeManager.clipboard = {
    services.wl-clip-persist = {
      enable = true;
      clipboardType = "regular";
    };
  };
}
