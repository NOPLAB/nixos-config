{
  config,
  lib,
  pkgs,
  ...
}:

{
  i18n.inputMethod = lib.mkIf config.profiles.desktop.enable {
    enable = true;
    type = "fcitx5";
    fcitx5.waylandFrontend = true;
    fcitx5.addons = with pkgs; [
      fcitx5-mozc
      fcitx5-gtk
    ];
  };
}
