{ pkgs, inputs, ... }:

let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in

{
  home.packages = [
    pkgs.btop
    pkgs.dust
    pkgs.cowsay

    agents.claude-code
    agents.codex
    agents.antigravity-cli
    agents.hermes-agent
    agents.omo-ai
  ];
}
