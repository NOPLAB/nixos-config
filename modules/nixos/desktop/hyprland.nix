# Plasma に加えて、ログイン画面で選べる Hyprland セッションを用意する。
# 見た目とキー操作は home/nop/hyprland.nix と dotfiles/ にある。
{ config, lib, ... }:

{
  config = lib.mkIf config.profiles.desktop.enable {
    programs.hyprland.enable = true;

    # hyprlock は指紋を fprintd から直接読む。PAM 側でも指紋を待つと、
    # パスワードを入力しても待ち時間が終わるまで解除されない。
    security.pam.services.hyprlock.fprintAuth = false;
  };
}
