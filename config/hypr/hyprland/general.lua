hl.config({
    general = {
        gaps_in = 2,
        gaps_out = 0,
        gaps_workspaces = 2,
        border_size = 1,
        col = {
            active_border = "rgba(a9bfe8cc)",      -- the blue and the glass edge in config/quickshell/theme/Tone.qml
            inactive_border = "rgba(ccd9ff29)",
        },
        resize_on_border = true,
        -- no_focus_fallback = true, -- Check if this exists in 0.55
        layout = "dwindle",
        allow_tearing = true,
    },

    dwindle = {
        preserve_split = true,
        smart_split = false,
        smart_resizing = true,
    },

    decoration = {
        rounding = 16,
        blur = {
            enabled = true,
            xray = false,
            special = false,
            new_optimizations = true,
            size = 4,
            passes = 2,
            brightness = 1,
            noise = 0.01,
            contrast = 1,
            popups = true,
            popups_ignorealpha = 0.6,
        },
        dim_inactive = false,
        dim_strength = 0.4,
        dim_special = 0,

		shadow = {
			enabled = true,     -- floating windows only, see rules.lua
			range = 36,
			render_power = 3,
			offset = "0 10",
			color = "rgba(05080f2e)",
		},

		glow = {
			enabled = false,
		}

    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})
