# Usage: hypr-menu power|keys|clipboard|shot-region|shot-screen

shot_file() {
  mkdir -p "$HOME/Pictures/Screenshots"
  echo "$HOME/Pictures/Screenshots/Screenshot_$(date +%Y%m%d_%H%M%S).png"
}

finish_shot() {
  wl-copy --type image/png <"$1"
  notify-send -i "$1" "スクリーンショット" "保存して、コピーしたよ"
}

case "${1:-}" in
power)
  choice=$(printf '%s\n' "󰌾  ロック" "󰒲  スリープ" "󰍃  ログアウト" "󰜉  再起動" "󰐥  電源を切る" |
    rofi -dmenu -i -p "電源" -theme-str 'window {width: 320px;} listview {lines: 5;}') || exit 0
  case "$choice" in
  *ロック) loginctl lock-session ;;
  *スリープ) systemctl suspend ;;
  *ログアウト)
    systemctl --user stop hyprland-session.target
    hyprctl dispatch 'hl.dsp.exit()'
    ;;
  *再起動) systemctl reboot ;;
  *電源を切る) systemctl poweroff ;;
  esac
  ;;
keys)
  rofi -dmenu -i -p "キー操作" -theme-str '* {font: "Noto Sans Mono CJK JP 12";} window {width: 720px;} listview {lines: 14;}' \
    <"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/keys.txt" >/dev/null || true
  ;;
clipboard)
  choice=$(cliphist list | rofi -dmenu -i -p "コピーの履歴" -display-columns 2) || exit 0
  printf '%s' "$choice" | cliphist decode | wl-copy
  ;;
shot-region)
  area=$(slurp -d -b 07090d88 -c 7dcfffff -w 2) || exit 0
  file=$(shot_file)
  grim -g "$area" "$file"
  finish_shot "$file"
  ;;
shot-screen)
  output=$(hyprctl monitors | awk '/^Monitor/ {name = $2} /focused: yes/ {print name}')
  file=$(shot_file)
  grim -o "$output" "$file"
  finish_shot "$file"
  ;;
*)
  echo "usage: hypr-menu power|keys|clipboard|shot-region|shot-screen" >&2
  exit 2
  ;;
esac
