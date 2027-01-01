# Hyprland session: Caelestia shell, lock screen and key bindings.
{
  inputs,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  target = "hyprland-session.target";
  caelestia = inputs.caelestia-shell;
  inherit (pkgs.stdenv.hostPlatform) system;

  # Photo by Leonie Zettl (Unsplash License), cropped to 2560x1600:
  # https://unsplash.com/photos/a-view-of-a-mountain-range-at-dusk-swGD6c8XYHM
  wallpaper = ../../config/hypr/wallpaper.jpg;

  launchApp = pkgs.writeShellScriptBin "launch-app" ''
    dir=$1
    shift
    exec ${pkgs.systemd}/bin/systemd-run --user --quiet --collect --slice=app.slice --property=ExitType=cgroup \
      --expand-environment=no --working-directory="''${dir:-$HOME}" \
      -- ${pkgs.coreutils}/bin/env "$@"
  '';

  # The upstream wrapper points fontconfig at three fonts only, and every app
  # opened from the launcher would inherit that and lose Japanese fonts. Use the
  # system configuration and install those fonts in the profile instead.
  shell = caelestia.packages.${system}.with-cli.overrideAttrs (old: {
    postInstall =
      builtins.replaceStrings [ "--set FONTCONFIG_FILE" ] [ "--set CAELESTIA_UNUSED_FONTCONFIG" ]
        old.postInstall;
    # Start apps in their own systemd unit. As children of the shell they would
    # inherit its Qt 6.12 paths and be killed whenever the shell restarts.
    postPatch = (old.postPatch or "") + ''
      substituteInPlace modules/launcher/services/Apps.qml \
        --replace-fail 'entry.execute();' 'Quickshell.execDetached(["${launchApp}/bin/launch-app", entry.workingDirectory, ...entry.command]);'

      # The clocks are hard-coded to bold; use the thin cuts of Jost instead.
      substituteInPlace modules/background/DesktopClock.qml \
        --replace-fail '* 3 * root.clockScale).weight(Font.Bold)' '* 3 * root.clockScale).weight(Font.ExtraLight)' \
        --replace-fail '* 3 * root.clockScale).build()' '* 3 * root.clockScale).weight(Font.ExtraLight).build()' \
        --replace-fail 'letterSpacing(4).weight(Font.Bold)' 'letterSpacing(4).weight(Font.Normal)' \
        --replace-fail 'letterSpacing(2).weight(Font.Medium)' 'letterSpacing(2).weight(Font.Light)' \
        --replace-fail 'Layout.preferredWidth: 4 * root.clockScale' 'Layout.preferredWidth: 1'
      substituteInPlace modules/dashboard/dash/DateTime.qml \
        --replace-fail 'weight(Font.DemiBold)' 'weight(Font.Light)'
    '';
  });
  cli = caelestia.inputs.caelestia-cli.packages.${system}.default;

  # The settings window writes to these files, so they are copied once instead of
  # being linked read-only. Delete ~/.config/caelestia/shell.json to start over.
  caelestiaSetup = pkgs.writeShellApplication {
    name = "caelestia-setup";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      config="''${XDG_CONFIG_HOME:-$HOME/.config}/caelestia"
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/caelestia"
      wallpapers="$HOME/Pictures/Wallpapers"
      mkdir -p "$config" "$wallpapers"

      # config.json also stops Caelestia from recolouring GTK, Qt, Discord and
      # other apps, which would show up in the Plasma session too.
      for file in shell.json config.json; do
        [ -e "$config/$file" ] || install -m 644 "${../../config/caelestia}/$file" "$config/$file"
      done
      [ -e "$wallpapers/misty-mountains.jpg" ] || install -m 644 ${wallpaper} "$wallpapers/misty-mountains.jpg"

      [ -e "$state/scheme.json" ] || ${cli}/bin/caelestia scheme set -n nop || true
      [ -e "$state/wallpaper/path.txt" ] || ${cli}/bin/caelestia wallpaper set "$wallpapers/misty-mountains.jpg" || true
    '';
  };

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
    text = builtins.readFile ../../config/hypr/hypr-menu.sh;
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
  imports = [ caelestia.homeManagerModules.default ];

  config = lib.mkIf osConfig.profiles.desktop.enable {
    programs.caelestia = {
      enable = true;
      package = shell;
      systemd = {
        inherit target;
        # The rest of the system keeps Japanese dates.
        environment = [ "LC_TIME=en_US.UTF-8" ];
      };
      cli = {
        enable = true;
        package = cli;
      };
    };

    home.packages = [
      hyprMenu
      pkgs.hyprlock
      pkgs.rofi
      pkgs.wl-clipboard
      pkgs.brightnessctl
      pkgs.playerctl
      pkgs.pwvucontrol
      pkgs.bibata-cursors
      pkgs.papirus-icon-theme
      pkgs.nerd-fonts.jetbrains-mono
      pkgs.nerd-fonts.caskaydia-cove
      pkgs.material-symbols
      pkgs.jost
    ];
    fonts.fontconfig.enable = true;

    xdg.configFile = {
      "hypr/hyprland.lua".source = ../../config/hypr/hyprland.lua;
      "hypr/keys.txt".source = ../../config/hypr/keys.txt;
      "hypr/hypridle.conf".source = ../../config/hypr/hypridle.conf;
      "hypr/hyprlock.conf".source = ../../config/hypr/hyprlock.conf;
      "hypr/wallpaper.jpg".source = wallpaper;
      "caelestia/schemes/nop/default/dark.txt".source = ../../config/caelestia/scheme-dark.txt;
      "rofi/config.rasi".source = ../../config/rofi/config.rasi;
    };

    # Started by hyprland.lua only, so none of this runs in the Plasma session.
    systemd.user.targets.hyprland-session.Unit = {
      Description = "Hyprland session";
      BindsTo = [ "graphical-session.target" ];
      Wants = [ "graphical-session-pre.target" ];
      After = [ "graphical-session-pre.target" ];
    };

    systemd.user.services = {
      caelestia.Service.ExecStartPre = "${caelestiaSetup}/bin/caelestia-setup";
      hypr-idle = service "Idle and lock management" "${pkgs.hypridle}/bin/hypridle";
      hypr-polkit = service "Authentication dialogs" "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent";
      hypr-clipboard = service "Clipboard history" "${pkgs.wl-clipboard}/bin/wl-paste --watch ${pkgs.cliphist}/bin/cliphist store";
    };
  };
}
