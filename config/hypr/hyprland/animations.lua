-- The same motion as config/quickshell: arrivals fade in over a short way and settle, what is already
-- on screen starts and stops gently, and nothing crosses the whole screen. Speeds are tenths of a second.
hl.curve("linear", { type = "bezier", points = { {0, 0}, {1, 1} } })
hl.curve("crazyshot", { type = "bezier", points = { {0.1, 1.5}, {0.76, 0.92} } })
hl.curve("settle", { type = "bezier", points = { {0.33, 1}, {0.68, 1} } })
hl.curve("glide", { type = "bezier", points = { {0.45, 0.05}, {0.35, 1} } })
hl.curve("soft", { type = "bezier", points = { {0.35, 0}, {0.5, 1} } })

hl.animation({ leaf = "windowsIn",   enabled = true, speed = 3.6, bezier = "settle", style = "popin 97%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 1.8, bezier = "soft",   style = "popin 98%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4.8, bezier = "glide" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 3.6, bezier = "glide",  style = "slidefade 6%" })

hl.animation({ leaf = "fadeIn",        enabled = true, speed = 2.6, bezier = "soft" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.8, bezier = "soft" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 2.6, bezier = "soft" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.8, bezier = "soft" })
hl.animation({ leaf = "border",        enabled = true, speed = 2.6, bezier = "soft" })
