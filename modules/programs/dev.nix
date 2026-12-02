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
        # gitFull ships git-credential-libsecret (plain git doesn't)
        package = pkgs.gitFull;
        settings = {
          user = {
            name = "Jorink";
            email = "maxjorink@gmail.com";
          };
          # store HTTPS credentials in gnome-keyring (persisted, unlocked at login)
          credential.helper = "libsecret";
        };
      };
      programs.lazygit.enable = true;
    };
}
