-- Saved screenshots go to ~/Pictures/Screenshots, hyprscreenshot's default.
-- Keep in sync with the screenshot binds in ../../niri/config.kdl
local function region(args)
    return "region=$(slurp) && hyprscreenshot --notify --region \"$region\" " .. args
end

-- Rhine has its own capture tool. The rest is for when it is not running.
local function rhine(mode, otherwise)
    return os.getenv("HOME") .. "/.local/bin/rhine capture " .. mode .. " || { " .. otherwise .. "; }"
end

return {
    area   = rhine("area", region("--action copy,save")), -- select, annotate, then copy or save
    copy   = rhine("copy", region("--action copy")),
    screen = rhine("screen", "hyprscreenshot --notify --all"),
    edit   = rhine("area", "hyprscreenshot --notify"),
    ocr    = rhine("text", "~/.config/hypr/scripts/ocr"),
}
