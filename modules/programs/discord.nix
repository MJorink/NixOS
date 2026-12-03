{
  flake.modules.homeManager.discord =
    { pkgs, ... }:
    let
      # Discord 1.0.x dropped the legacy `<userData>/<version>/modules` loader
      # that nixpkgs stages, and only finds bundled modules through
      # `localModulesRoot` in resources/build_info.json. Without it Discord dies
      # with "Cannot find module 'discord_desktop_core'".
      discord = pkgs.discord.override {
        unwrappedDiscord = pkgs.discord.unwrappedDiscord.overrideAttrs (old: {
          postInstall = (old.postInstall or "") + ''
            info=$out/opt/Discord/resources/build_info.json
            ${pkgs.jq}/bin/jq --arg root "$out/opt/Discord/modules" \
              '. + { localModulesRoot: $root, disableUpdater: true }' \
              "$info" > "$info.tmp"
            mv "$info.tmp" "$info"
          '';
        });
      };
    in
    {
      home.packages = [ discord ];
    };
}
