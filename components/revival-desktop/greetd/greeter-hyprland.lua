-- Minimal Hyprland for the Revival login screen.
hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.6 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.config({
    input = { kb_layout = "de", kb_variant = "mac", touchpad = { natural_scroll = true, tap_to_click = true } },
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0 },
    animations = { enabled = false },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})
hl.on("hyprland.start", function()
    hl.exec_cmd("QML_IMPORT_PATH=/usr/lib/qt6/qml qs -p /usr/share/revival/greeter; hyprctl dispatch 'hl.dsp.exit()'")
end)
