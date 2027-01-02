require("hyprland.utils")
local colors = require("colors")

-- Window Rules
frule("clipse", "800 650")
frule("(thunar|org\\.kde\\.dolphin)", "800 600", "filemanager-float")
frule("(org\\.pulseaudio\\.pavucontrol|blueberry\\.py|org\\.gnome\\.Settings)", "800 600", "settings-float")
frule("(rmpc|Cider|cider)", "1440 1080", "music-float")
frule("(steam|Steam)")

hl.window_rule({
    name = "fullscreen-immediate",
    match = { fullscreen = true },
    immediate = true,
    opacity = "1.0 override"
})

hl.window_rule({
    name = "pin-bordercolor",
    match = { pin = 1 },
    border_color = colors.primary_fixed .. " " .. colors.primary_fixed_dim
})

-- Only what floats casts a shadow.
hl.window_rule({
    name = "tiled-no-shadow",
    match = { float = false },
    no_shadow = true
})

-- Layer Rules
hl.layer_rule({
    name = "gtk-layer-shell-blur",
    match = { namespace = "gtk-layer-shell" },
    blur = true,
    ignore_alpha = 0,
    xray = 0
})

hl.layer_rule({
  name = "noctalia",
  match = {
    namespace = "^noctalia-(bar-.+|notification|dock|panel|osd)$",
  },
  ignore_alpha = 0.5,
  blur = true,
  blur_popups = true,
})

-- config/quickshell. Hyprland blurs behind it and fades it, as the blur can only fade with the surface.
hl.layer_rule({
  name = "rhine",
  match = { namespace = "^rhine-(bar|stage|capture|toasts|osd|polkit)$" },
  ignore_alpha = 0.2,
  blur = true,
})
hl.layer_rule({
  name = "rhine-fade",
  match = { namespace = "^rhine-.*" },
  animation = "fade",
})
hl.layer_rule({
  name = "rhine-noanim",
  match = { namespace = "^rhine-(wallpaper|edge)$" },
  no_anim = true,
})

hl.layer_rule({
  name = "rsclip",
  match = {
    namespace = "rsclip",
  },
  ignore_alpha = 0.5,
  blur = true,
  blur_popups = true,
})

hl.layer_rule({
  name = "sttd",
  match = {
    namespace = "sttd",
  },
  ignore_alpha = 0.5,
  blur = false,
})



-- Permissions
hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
hl.permission("/usr/bin/obs", "screencopy", "allow")

hl.layer_rule({
  name = "nonchalant",
  match = { namespace = "^nonchalant.*" },
  blur = false,
})
