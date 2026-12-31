{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./file-manager.nix
    ./fonts.nix
    ./hyprland.nix
    ./input-method.nix
  ];

  options.profiles.desktop.enable = lib.mkEnableOption "the Plasma desktop and graphical applications";

  config = lib.mkIf config.profiles.desktop.enable {
    environment.sessionVariables.NIXOS_OZONE_WL = "1";

    # Wine applications can require 32-bit graphics drivers.
    hardware.graphics.enable32Bit = true;

    services.displayManager = {
      defaultSession = "plasma";
      sddm = {
        enable = true;
        wayland.enable = true;
      };
    };
    services.desktopManager.plasma6.enable = true;
    # QML modules the audio page of System Settings needs but does not pull in.
    environment.systemPackages = with pkgs.kdePackages; [
      kirigami-addons
      kitemmodels
    ];
    services.fprintd.enable = true;
    # SDDM includes the login PAM stack. KWallet needs the login password.
    security.pam.services.login = {
      fprintAuth = false;
      kwallet.enable = true;
    };
    services.printing.enable = true;
    # AirPrint / IPP Everywhere 対応プリンター（Canon imagePROGRAF TC-21 など）を
    # ドライバーなしで見つけて使えるようにする。
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
    # USB 接続でも IPP-over-USB でドライバーなしに印刷できるようにする。
    services.ipp-usb.enable = true;

    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    programs.firefox.enable = true;
    programs._1password-gui = {
      enable = true;
      polkitPolicyOwners = [ "nop" ];
    };

    users.users.nop.packages = [ pkgs.kdePackages.kate ];
  };
}
