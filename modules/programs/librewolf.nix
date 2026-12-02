{
  flake.modules.homeManager.librewolf = {
    programs.librewolf.enable = true;

    home.sessionVariables.BROWSER = "librewolf";

    xdg.mimeApps.defaultApplications =
      let
        browser = "librewolf.desktop";
      in
      {
        "text/html" = browser;
        "application/xhtml+xml" = browser;
        "x-scheme-handler/http" = browser;
        "x-scheme-handler/https" = browser;
        "x-scheme-handler/about" = browser;
        "x-scheme-handler/unknown" = browser;
      };
  };
}
