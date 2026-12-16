{
  pkgs,
  inputs,
  config,
  lib,
  ...
}:
let
  ai = inputs.numtide-ai-tools.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  options.darrint.ai = {
    enable = lib.mkEnableOption "AI coding and MCP tools";
  };

  config = lib.mkIf config.darrint.ai.enable {
    home.packages = [
      ai.opencode2
      ai.claude-code
      ai.grok
      pkgs.playwright-mcp
      pkgs.mcp-nixos
    ];
  };
}
