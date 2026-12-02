{
  flake.modules.nixos.dotnet =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.dotnet-sdk_10 ];
      environment.sessionVariables = {
        DOTNET_ROOT = "${pkgs.dotnet-sdk_10}/share/dotnet";
        DOTNET_CLI_TELEMETRY_OPTOUT = "1";
      };
    };
}
