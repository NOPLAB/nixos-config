# GUI applications, enabled with the NixOS profiles.desktop.enable option.
{
  lib,
  osConfig,
  pkgs,
  inputs,
  ...
}:

let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  hermes = inputs.hermes.packages.${pkgs.stdenv.hostPlatform.system};
  officeApps = [
    "Word"
    "Excel"
    "PowerPoint"
    "Outlook"
    "OneNote"
    "Access"
    "Publisher"
  ];
in

{
  config = lib.mkIf osConfig.profiles.desktop.enable {
    home.packages = [
      pkgs.xeyes
      pkgs.discord
      pkgs.slack
      pkgs.spotify
      pkgs.obsidian
      pkgs.solidcraft
      pkgs.bottles-office
      pkgs.newerPkgs.winboat
      pkgs.newerPkgs.chatgpt
      hermes.desktop
      (agents.claude-desktop.override {
        commandLineArgs = "--ozone-platform-hint=auto --enable-wayland-ime";
      })
      pkgs.tern
    ];

    xdg.desktopEntries = builtins.listToAttrs (
      map (app: {
        name = "microsoft-365-${lib.toLower app}";
        value = {
          name = "Microsoft ${app}";
          exec = ''${pkgs.bottles-office}/bin/bottles-cli run -b Microsoft-365 -p "Microsoft ${app}"'';
          icon = "applications-office";
          categories = [ "Office" ];
          terminal = false;
        };
      }) officeApps
    );
  };
}
