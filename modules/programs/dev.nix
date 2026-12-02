{
  flake.modules.nixos.dev =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.glab ];
    };

  flake.modules.homeManager.git = {
    programs.git = {
      enable = true;
      settings.user = {
        name = "Jorink";
        email = "maxjorink@gmail.com";
      };
    };
    programs.lazygit.enable = true;
  };
}
