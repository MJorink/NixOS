{
  flake.modules.nixos.claude-code =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.claude-code ];
      environment.sessionVariables.CLAUDE_CONFIG_DIR = "$HOME/.claude";
    };
}
