{
  flake.modules.nixos.dev =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.glab ];
    };

  flake.modules.homeManager.git = {
    programs.git.enable = true;
    programs.lazygit.enable = true;
  };
}
