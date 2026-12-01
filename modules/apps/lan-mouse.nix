# lan-mouse: share mouse/keyboard with another PC (Deskflow needs GNOME/KDE portals; this
# uses wlroots virtual-pointer/keyboard). The other PC must run lan-mouse too.
{
  flake.modules.nixos.lan-mouse = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.lan-mouse ];
    networking.firewall.allowedUDPPorts = [ 4242 ];
    environment.persistence."/persist".users.jorink.directories = [ ".config/lan-mouse" ]; # config, TLS key, authorized peers
  };
}
