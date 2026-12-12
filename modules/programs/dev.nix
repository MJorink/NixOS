{
  flake.modules.nixos.dev =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.glab ];
    };

  flake.modules.homeManager.git =
    { pkgs, ... }:
    {
      programs.git = {
        enable = true;
        package = pkgs.gitFull;
        settings = {
          user = {
            name = "Jorink";
            email = "maxjorink@gmail.com";
          };
          credential.helper = "libsecret";
        };
      };
      programs.lazygit.enable = true;
    };
}
