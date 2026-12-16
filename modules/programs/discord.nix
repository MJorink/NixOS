{
  # Discord as Vesktop (Vencord built in), dressed in ricewind012's Adwaita
  # "Discord GNOME Theme" with Yaru's orange and Ubuntu Sans.
  flake.modules.homeManager.discord = {
    programs.vesktop = {
      enable = true;

      # Settings changed in the app survive; these values win on every switch.
      mutableSettings = true;
      vencord.mutableSettings = true;

      settings = {
        discordBranch = "stable";
        # Discord's own titlebar, which the theme turns into a GNOME header bar.
        customTitleBar = true;
      };

      vencord.settings = {
        enabledThemes = [ "yaru.css" ];
        # Icons in the server settings sidebar, as the theme expects.
        plugins.ThemeAttributes.enabled = true;
      };

      # The upstream stylesheet is imported live: Discord renames its classes
      # often, and the theme keeps up with it.
      vencord.themes.yaru = ''
        /**
         * @name Yaru
         * @description Discord GNOME Theme (ricewind012) with Yaru's accent and fonts.
         * @author ricewind
         */

        @import url("https://raw.githubusercontent.com/ricewind012/discord-gnome-theme/dist/dist/index.css");

        :root {
          --option-accent-color: #e95420; /* Yaru orange, not GNOME's #ed5b00 */

          /* minimize, maximize, close, like the GNOME button-layout */
          --titlebar-close-button: flex;
          --titlebar-maximize-button: flex;
          --titlebar-minimize-button: flex;
          --titlebar-buttons-count: 3;

          --document-font-family: "Ubuntu Sans", sans-serif;
          --monospace-font-family: "Ubuntu Sans Mono", monospace;
        }
      '';
    };
  };
}
