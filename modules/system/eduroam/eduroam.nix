{
  # eduroam (Windesheim) CA from the geteduroam/CAT installer. / is a tmpfs, so the
  # cert lives here; the connection profile itself (with the password) sits in the
  # persisted /etc/NetworkManager/system-connections.
  flake.modules.nixos.eduroam = {
    environment.etc."NetworkManager/certs/eduroam-windesheim-ca.pem".source = ./windesheim-ca.pem;
  };
}
