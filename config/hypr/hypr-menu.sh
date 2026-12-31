# Usage: hypr-menu keys|clipboard|shot-region|shot-screen|logout

shot_file() {
  mkdir -p "$HOME/Pictures/Screenshots"
  echo "$HOME/Pictures/Screenshots/Screenshot_$(date +%Y%m%d_%H%M%S).png"
}

finish_shot() {
  wl-copy --type image/png <"$1"
  notify-send -i "$1" "Screenshot" "Saved and copied"
}

case "${1:-}" in
keys)
  rofi -dmenu -i -p "Keys" -theme-str '* {font: "Noto Sans Mono CJK JP 12";} window {width: 720px;} listview {lines: 14;}' \
    <"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/keys.txt" >/dev/null || true
  ;;
clipboard)
  choice=$(cliphist list | rofi -dmenu -i -p "Clipboard" -display-columns 2) || exit 0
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
logout)
  # Called by the shell, which the first command stops: run both outside of it.
  systemd-run --user --quiet --collect --setenv=HYPRLAND_INSTANCE_SIGNATURE="$HYPRLAND_INSTANCE_SIGNATURE" \
    --setenv=PATH="$PATH" bash -c "systemctl --user stop hyprland-session.target; hyprctl dispatch 'hl.dsp.exit()'"
  ;;
*)
  echo "usage: hypr-menu keys|clipboard|shot-region|shot-screen|logout" >&2
  exit 2
  ;;
esac
