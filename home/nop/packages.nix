{ pkgs, inputs, ... }:

let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  hermes = inputs.hermes.packages.${pkgs.stdenv.hostPlatform.system};
in

{
  home.packages = [
    pkgs.btop
    pkgs.dust
    pkgs.cowsay

    agents.claude-code
    agents.codex
    agents.antigravity-cli
    hermes.default
    agents.omo-ai
  ];
}
