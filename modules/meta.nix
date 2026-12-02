{ lib, ... }:
{
  options.my = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.raw;
    default = { };
    description = "Settings shared across the configuration.";
  };

  config.my = rec {
    username = "jorink";
    flakeDir = "NixOS";
    flakePath = "/home/${username}/${flakeDir}";
  };
}
