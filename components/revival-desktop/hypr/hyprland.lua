-- Revival OS – Hyprland configuration (Hyprland ≥ 0.57, Lua config).
-- Installed to /usr/share/revival/hypr/hyprland.lua; ~/.config/hypr/hyprland.lua loads it and may
-- add personal tweaks after the require.
--
-- Keyboard: left ⌘ and Ctrl are swapped (ctrl:swap_lwin_lctl), so ⌘C/⌘V/⌘W/⌘Q … work in every
-- app like on macOS. In this file "CTRL" therefore means the ⌘ key and "SUPER" the Ctrl key.

local QS = "qs -c revival ipc call "

-- Built-in Retina display: 2560×1600 at 1.6 → 1600×1000 logical (like macOS "more space")
hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.6 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("SAL_USE_VCLPLUGIN", "gtk3")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

hl.config({
    general = {
        gaps_in = 6,
        gaps_out = 10,
        border_size = 0,
        layout = "dwindle",
        resize_on_border = true,
        extend_border_grab_area = 12,
        snap = { enabled = true, window_gap = 8, monitor_gap = 10 },
    },
    decoration = {
        rounding = 14,
        rounding_power = 2.4,           -- squircle-ish corners
        shadow = { enabled = true, range = 28, render_power = 3, color = 0x55000000, offset = { 0, 8 } },
        blur = { enabled = true, size = 8, passes = 3, vibrancy = 0.2, noise = 0.02, popups = true },
    },
    animations = { enabled = true },
    input = {
        kb_layout = "de",
        kb_variant = "mac",
        kb_options = "ctrl:swap_lwin_lctl",
        repeat_rate = 35,
        repeat_delay = 300,
        follow_mouse = 1,
        sensitivity = 0.15,
        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            clickfinger_behavior = true,    -- two-finger click = right click
            disable_while_typing = true,
            scroll_factor = 0.6,
            drag_3fg = 0,
        },
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        focus_on_activate = true,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
        allow_session_lock_restore = true,
    },
    dwindle = { preserve_split = true },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})

hl.curve("revival", { type = "bezier", points = { { 0.22, 1 }, { 0.36, 1 } } })
hl.curve("soft", { type = "spring", mass = 1, stiffness = 260, damping = 26 })
hl.animation({ leaf = "windows", enabled = true, speed = 4.2, spring = "soft" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3.6, spring = "soft", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.6, bezier = "revival", style = "popin 90%" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.5, bezier = "revival" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.5, bezier = "revival", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "revival", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.5, bezier = "revival", style = "slide" })

-- macOS-like: new windows float, centered.
hl.window_rule({ name = "float-everything", match = { class = ".*" }, float = true, center = true })
hl.window_rule({ name = "no-maximize-events", match = { class = ".*" }, suppress_event = "maximize" })

-- Frosted glass behind the shell's panels (transparent pixels stay sharp).
for _, ns in ipairs({ "revival-bar", "revival-dock", "revival-launcher", "revival-control",
                      "revival-menu", "revival-notifications", "revival-osd", "revival-polkit" }) do
    hl.layer_rule({ name = "blur-" .. ns, match = { namespace = ns }, blur = true, ignore_alpha = 0.3 })
end
hl.layer_rule({ name = "no-anim-wallpaper", match = { namespace = "revival-wallpaper" }, no_anim = true })

-- Trackpad: three fingers left/right switch desktops.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Shortcuts (CTRL = ⌘ key)
hl.bind("CTRL + space", hl.dsp.exec_cmd(QS .. "launcher toggle"), { desc = "Suche" })
hl.bind("CTRL + Tab", hl.dsp.window.cycle_next(), { desc = "Nächstes Fenster" })
hl.bind("CTRL + ALT + Escape", hl.dsp.window.kill(), { desc = "Programm sofort beenden" })
hl.bind("CTRL + SUPER + Q", hl.dsp.exec_cmd(QS .. "lock lock"), { desc = "Bildschirm sperren" })
hl.bind("CTRL + SUPER + F", hl.dsp.window.fullscreen(), { desc = "Vollbild" })
hl.bind("CTRL + SHIFT + 3", hl.dsp.exec_cmd("revival-screenshot screen"), { desc = "Bildschirmfoto" })
hl.bind("CTRL + SHIFT + 4", hl.dsp.exec_cmd("revival-screenshot area"), { desc = "Bildschirmfoto (Bereich)" })
hl.bind("CTRL + ALT + T", hl.dsp.exec_cmd("foot"), { desc = "Terminal" })
hl.bind("CTRL + SHIFT + E", hl.dsp.exec_cmd("revival-files"), { desc = "Dateien" })
hl.bind("CTRL + comma", hl.dsp.exec_cmd(QS .. "settings open appearance"), { desc = "Einstellungen" })
hl.bind("SUPER + left", hl.dsp.focus({ workspace = "e-1" }), { desc = "Arbeitsfläche links" })
hl.bind("SUPER + right", hl.dsp.focus({ workspace = "e+1" }), { desc = "Arbeitsfläche rechts" })
hl.bind("SUPER + SHIFT + left", hl.dsp.window.move({ workspace = "e-1" }))
hl.bind("SUPER + SHIFT + right", hl.dsp.window.move({ workspace = "e+1" }))
for i = 1, 9 do
    hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }))
end
hl.bind("CTRL + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("CTRL + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Hardware keys → the shell's on-screen display
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(QS .. "osd volumeUp"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(QS .. "osd volumeDown"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd(QS .. "osd mute"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(QS .. "osd brightnessUp"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(QS .. "osd brightnessDown"), { locked = true, repeating = true })
hl.bind("XF86KbdBrightnessUp", hl.dsp.exec_cmd("brightnessctl -d '*::kbd_backlight' set 10%+"), { locked = true, repeating = true })
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd("brightnessctl -d '*::kbd_backlight' set 10%-"), { locked = true, repeating = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
-- Closing the lid locks the screen (logind then suspends); also works while locked.
hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd(QS .. "lock lock"), { locked = true })
hl.bind("XF86LaunchA", hl.dsp.exec_cmd(QS .. "launcher toggle"))      -- F3 "Mission Control"
hl.bind("XF86Search", hl.dsp.exec_cmd(QS .. "launcher toggle"))

hl.on("hyprland.start", function()
    hl.exec_cmd("revival-session-start")
end)
