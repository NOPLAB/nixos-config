-- Hyprland 0.55+ (Lua). 保存すると自動で読み直される。
-- キーの一覧は keys.txt にもある（SUPER + / で表示）。変えたら両方直す。

local terminal = "tern"
local files    = "arke"
local browser  = "firefox"

---- モニター ----------------------------------------------------------------
-- 机の外付け2枚は上段、本体は下段の中央。ほかのモニターは右に並ぶ。
hl.monitor({ output = "",                          mode = "preferred",    position = "auto",      scale = "auto" })
hl.monitor({ output = "eDP-1",                     mode = "2560x1600@60", position = "1006x1080", scale = 1.25 })
hl.monitor({ output = "desc:Dell Inc. DELL SE2722H", mode = "1920x1080@75", position = "0x0",     scale = 1 })
hl.monitor({ output = "desc:Dell Inc. DELL S2421HSX", mode = "1920x1080@75", position = "1920x0", scale = 1 })

---- 環境変数 ----------------------------------------------------------------
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
-- KDE アプリの配色と「アプリで開く」の一覧を Plasma と同じにする。
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("XDG_MENU_PREFIX", "plasma-")

---- 自動起動 ----------------------------------------------------------------
hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd PATH DISPLAY WAYLAND_DISPLAY "
        .. "HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XCURSOR_THEME XCURSOR_SIZE "
        .. "QT_QPA_PLATFORMTHEME XDG_MENU_PREFIX && systemctl --user start hyprland-session.target")
    hl.exec_cmd("fcitx5 -d --replace")
end)

---- 見た目 ------------------------------------------------------------------
hl.config({
    general = {
        gaps_in     = 2,
        gaps_out    = 3,
        border_size = 2,
        col = {
            active_border   = { colors = { "rgba(a9c6d8ee)", "rgba(dae7efee)" }, angle = 45 },
            inactive_border = "rgba(1c232ccc)",
        },
        resize_on_border = true,
        layout = "dwindle",
    },
    decoration = {
        rounding         = 16,
        active_opacity   = 1.0,
        inactive_opacity = 0.96,
        shadow = { enabled = false },
        blur = {
            enabled  = true,
            size     = 7,
            passes   = 3,
            vibrancy = 0.2,
        },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        focus_on_activate        = true,
        mouse_move_enables_dpms  = true,
        key_press_enables_dpms   = true,
        background_color         = "rgba(0a0d12ff)",
    },
    xwayland = { force_zero_scaling = true },
    ecosystem = { no_update_news = true },
})

hl.curve("snap",   { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.animation({ leaf = "windows",    enabled = true, speed = 4, bezier = "snap", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "snap", style = "popin 90%" })
hl.animation({ leaf = "border",     enabled = true, speed = 5, bezier = "snap" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3, bezier = "snap" })
hl.animation({ leaf = "layers",     enabled = true, speed = 3, bezier = "snap", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "snap", style = "slide" })

---- 入力 --------------------------------------------------------------------
hl.config({
    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        touchpad = {
            natural_scroll = true,
            scroll_factor  = 0.3,
        },
        -- ペンとタッチは、いつも本体の画面に対応させる。
        tablet      = { output = "eDP-1" },
        touchdevice = { output = "eDP-1" },
    },
})
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

---- キー操作 ----------------------------------------------------------------
local function run(keys, cmd, opts)
    hl.bind(keys, hl.dsp.exec_cmd(cmd), opts)
end

-- Caelestia のパネルを開く / 閉じる。
local function panel(keys, name, opts)
    hl.bind(keys, hl.dsp.global("caelestia:" .. name), opts)
end

run("SUPER + Return", terminal)
run("SUPER + E", files)
run("SUPER + B", browser)
panel("SUPER + Space", "launcher")
panel("SUPER + D", "dashboard")
panel("SUPER + N", "sidebar")
panel("SUPER + U", "utilities")
panel("SUPER + comma", "nexus")
panel("SUPER + Escape", "session")
run("SUPER + Tab", "rofi -show window")
run("SUPER + V", "hypr-menu clipboard")
run("SUPER + slash", "hypr-menu keys")
run("SUPER + ALT + L", "loginctl lock-session")
run("SUPER + SHIFT + S", "hypr-menu shot-region")
run("Print", "hypr-menu shot-screen")

hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("ALT + F4", hl.dsp.window.close())
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind("SUPER + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + R", hl.dsp.layout("togglesplit"))
hl.bind("ALT + Tab", hl.dsp.window.cycle_next())

-- 矢印キーでも Vim の HJKL でも同じ操作ができる。
local step = 60
local dirs = {
    { keys = { "left",  "H" }, dir = "left",  dx = -step, dy = 0 },
    { keys = { "down",  "J" }, dir = "down",  dx = 0,     dy = step },
    { keys = { "up",    "K" }, dir = "up",    dx = 0,     dy = -step },
    { keys = { "right", "L" }, dir = "right", dx = step,  dy = 0 },
}
for _, d in ipairs(dirs) do
    for _, key in ipairs(d.keys) do
        hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = d.dir }))
        hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ direction = d.dir }))
        hl.bind("SUPER + CTRL + " .. key, hl.dsp.window.resize({ x = d.dx, y = d.dy, relative = true }), { repeating = true })
    end
end

for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("scratch"))
hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:scratch" }))

hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

local held = { locked = true, repeating = true }
run("XF86AudioRaiseVolume", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", held)
run("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", held)
panel("XF86MonBrightnessUp", "brightnessUp", held)
panel("XF86MonBrightnessDown", "brightnessDown", held)
local once = { locked = true }
run("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", once)
run("XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", once)
run("XF86AudioPlay", "playerctl play-pause", once)
run("XF86AudioNext", "playerctl next", once)
run("XF86AudioPrev", "playerctl previous", once)

---- ウィンドウごとの決まり --------------------------------------------------
hl.window_rule({ name = "no-app-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})
hl.window_rule({
    name = "float-dialogs",
    match = { class = "^(com\\.saivert\\.pwvucontrol|org\\.kde\\.kdialog|systemsettings|org\\.kde\\.polkit.*|hyprpolkitagent|1[pP]assword)$" },
    float = true,
    center = true,
})
hl.window_rule({ name = "float-pip", match = { title = "^(Picture-in-Picture|ピクチャーインピクチャー)$" }, float = true, pin = true })

for _, ns in ipairs({ "rofi" }) do
    hl.layer_rule({ name = "blur-" .. ns, match = { namespace = "^" .. ns .. "$" }, blur = true, ignore_alpha = 0.3 })
end
