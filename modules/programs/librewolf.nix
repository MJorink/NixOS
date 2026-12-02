{
  flake.modules.homeManager.librewolf = {
    programs.librewolf = {
      enable = true;
      settings = {
        # Hardware video decoding through VA-API (intel-media-driver / iHD).
        "media.ffmpeg.vaapi.enabled" = true;
        "media.hardware-video-decoding.force-enabled" = true;
        "widget.dmabuf.force-enabled" = true;
        # The X270's HD 620 (Kaby Lake) can't decode AV1 in hardware; without
        # AV1, YouTube falls back to VP9/H.264, which the GPU does decode.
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
