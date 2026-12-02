{
  flake.modules.homeManager.supersonic =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.supersonic ];
    };
}
