# Hyprland session: bar, launcher, notifications, lock screen and key bindings.
{
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  target = "hyprland-session.target";

  wallpaper = pkgs.runCommand "hyprland-wallpaper.png" {
    nativeBuildInputs = [ pkgs.resvg ];
  } "resvg ${../../dotfiles/hypr/wallpaper.svg} $out";

  # swaync ships a D-Bus file claiming org.freedesktop.Notifications. Keep the
  # package out of the profile, otherwise it could replace Plasma's notifications.
  swayncClient = pkgs.writeShellScriptBin "swaync-client" ''
    exec ${pkgs.swaynotificationcenter}/bin/swaync-client "$@"
  '';

  hyprMenu = pkgs.writeShellApplication {
    name = "hypr-menu";
    runtimeInputs = with pkgs; [
      rofi
      cliphist
      wl-clipboard
      grim
      slurp
      libnotify
    ];
    # hyprctl must match the running compositor, so it comes from the system PATH.
    text = builtins.readFile ../../dotfiles/hypr/hypr-menu.sh;
  };

  service = description: exec: {
    Unit = {
      Description = description;
      PartOf = [ target ];
      After = [ target ];
    };
    Service = {
      ExecStart = exec;
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install.WantedBy = [ target ];
  };
in

{
  config = lib.mkIf osConfig.profiles.desktop.enable {
    home.packages = [
      hyprMenu
      swayncClient
      pkgs.hyprlock
      pkgs.rofi
      pkgs.wl-clipboard
      pkgs.brightnessctl
      pkgs.playerctl
      pkgs.pwvucontrol
      pkgs.bibata-cursors
      pkgs.papirus-icon-theme
      pkgs.nerd-fonts.jetbrains-mono
    ];
    fonts.fontconfig.enable = true;

    xdg.configFile = {
      "hypr/hyprland.lua".source = ../../dotfiles/hypr/hyprland.lua;
      "hypr/keys.txt".source = ../../dotfiles/hypr/keys.txt;
      "hypr/hypridle.conf".source = ../../dotfiles/hypr/hypridle.conf;
      "hypr/hyprlock.conf".source = ../../dotfiles/hypr/hyprlock.conf;
      "hypr/wallpaper.png".source = wallpaper;
      "hypr/hyprpaper.conf".text = ''
        splash = false
        wallpaper {
            monitor =
            path = ${wallpaper}
            fit_mode = cover
        }
      '';
      "waybar/config.jsonc".source = ../../dotfiles/waybar/config.jsonc;
      "waybar/style.css".source = ../../dotfiles/waybar/style.css;
      "rofi/config.rasi".source = ../../dotfiles/rofi/config.rasi;
      "swaync/config.json".source = ../../dotfiles/swaync/config.json;
      "swaync/style.css".source = ../../dotfiles/swaync/style.css;
    };

    # Started by hyprland.lua only, so none of this runs in the Plasma session.
    systemd.user.targets.hyprland-session.Unit = {
      Description = "Hyprland session";
      BindsTo = [ "graphical-session.target" ];
      Wants = [ "graphical-session-pre.target" ];
      After = [ "graphical-session-pre.target" ];
    };

    systemd.user.services = {
      hypr-waybar = service "Status bar" "${pkgs.waybar}/bin/waybar";
      hypr-paper = service "Wallpaper" "${pkgs.hyprpaper}/bin/hyprpaper";
      hypr-idle = service "Idle and lock management" "${pkgs.hypridle}/bin/hypridle";
      hypr-notifications = service "Notifications" "${pkgs.swaynotificationcenter}/bin/swaync";
      hypr-polkit = service "Authentication dialogs" "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent";
      hypr-clipboard = service "Clipboard history" "${pkgs.wl-clipboard}/bin/wl-paste --watch ${pkgs.cliphist}/bin/cliphist store";
    };
  };
}
