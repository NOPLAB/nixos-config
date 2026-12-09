{ lib, osConfig, pkgs, inputs, ... }:

let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  officeApps = [ "Word" "Excel" "PowerPoint" "Outlook" "OneNote" "Access" "Publisher" ];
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
  ] ++ lib.optionals osConfig.profiles.desktop.enable [
    pkgs.xeyes
    pkgs.discord
    pkgs.slack
    pkgs.spotify
    pkgs.obsidian
    pkgs.solidcraft
    pkgs.bottles-office
    pkgs.newerPkgs.winboat
    pkgs.newerPkgs.chatgpt
    agents.hermes-desktop
    (agents.claude-desktop.override {
      commandLineArgs = "--ozone-platform-hint=auto --enable-wayland-ime";
    })
    pkgs.tern
  ];

  xdg.desktopEntries = lib.mkIf osConfig.profiles.desktop.enable (
    builtins.listToAttrs (map (app: {
      name = "microsoft-365-${lib.toLower app}";
      value = {
        name = "Microsoft ${app}";
        exec = ''${pkgs.bottles-office}/bin/bottles-cli run -b Microsoft-365 -p "Microsoft ${app}"'';
        icon = "applications-office";
        categories = [ "Office" ];
        terminal = false;
      };
    }) officeApps)
  );
}
