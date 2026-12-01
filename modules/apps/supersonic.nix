# Supersonic: Subsonic/Jellyfin music client (Fyne; picks Wayland natively, plays via libmpv).
{
  flake.modules.nixos.supersonic = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.supersonic ];
    environment.persistence."/persist".users.jorink.directories = [ ".config/supersonic" ]; # servers, settings, themes
  };
}
