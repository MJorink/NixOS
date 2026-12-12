{
  flake.modules.homeManager.librewolf =
    { config, pkgs, ... }:
    {
      programs.librewolf = {
        enable = true;
        settings = {
          "media.ffmpeg.vaapi.enabled" = true;
          "media.hardware-video-decoding.force-enabled" = true;
          "widget.dmabuf.force-enabled" = true;
          "media.av1.enabled" = false;
        };
      };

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
