{ inputs, ... }:
{
  # Spotify patched by Spicetify with a Yaru theme of our own (./yaru): the
  # libadwaita-dark greys, Yaru's orange and Ubuntu Sans. spicetify-nix installs
  # the patched Spotify itself.
  flake.modules.homeManager.spotify = {
    imports = [ inputs.spicetify-nix.homeManagerModules.spicetify ];

    programs.spicetify = {
      enable = true;
      theme = {
        name = "Yaru";
        src = ./yaru;
        injectCss = true;
        injectThemeJs = false;
        replaceColors = true;
        overwriteAssets = false;
        homeConfig = true;
      };
      colorScheme = "dark";
    };
  };
}
