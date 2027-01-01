-- Saved screenshots go to ~/Pictures/Screenshots, hyprscreenshot's default.
-- Keep in sync with the screenshot binds in ../../niri/config.kdl
local function region(args)
    return "region=$(slurp) && hyprscreenshot --notify --region \"$region\" " .. args
end

return {
    area   = region("--action copy,save"),
    copy   = region("--action copy"),
    screen = "hyprscreenshot --notify --all",
    edit   = "hyprscreenshot --notify", -- interactive: select, annotate, then copy or save
    ocr    = "~/.config/hypr/scripts/ocr",
}
