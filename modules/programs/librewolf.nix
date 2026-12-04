{
  flake.modules.homeManager.librewolf =
    { config, pkgs, ... }:
    {
      # The package's desktop entry runs a bare `librewolf`, which only resolves
      # through the per-user profile on PATH. Apps that launch links with a
      # narrowed PATH (Claude Desktop keeps only /run/current-system/sw/bin and
      # the like) make GIO drop the entry as uninstalled and fall back to the
      # page's text/html handler: a text editor. Point Exec at the store path,
      # in a copy that shadows the profile's entry from ~/.local/share.
      xdg.dataFile."applications/librewolf.desktop".source =
        let
          pkg = config.programs.librewolf.finalPackage;
        in
        pkgs.runCommand "librewolf.desktop" { } ''
          sed 's|^Exec=librewolf |Exec=${pkg}/bin/librewolf |' \
            ${pkg}/share/applications/librewolf.desktop > $out
        '';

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
