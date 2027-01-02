require("hyprland.utils")

-- Variables
local terminal = "kitty"
local browser = "app.zen_browser.zen"
local screenshot = require("hyprland.screenshot")
local filemanager = "thunar"
local shell = os.getenv("HOME") .. "/.local/bin/rhine toggle " -- Rhine or Noctalia, whichever is in use
local powermenu = shell .. "session"
local launcher = shell .. "launcher"
local settings = shell .. "controls"
local lockscreen = os.getenv("HOME") .. "/.local/bin/rhine lock" -- hyprlock, if Rhine is not in use
local musicplayer = "kitty --class rmpc -e rmpc"
local clipboard = shell .. "clipboard || kitty --class clipse -e clipse"
local overview = shell .. "overview"


-- Basic binds
bindm("Q", disp.window.close())
bindm_run("L", lockscreen)
bindm_run("Escape", powermenu)
bindm_run("SHIFT + R", "hyprctl reload")

bindm_run("M", musicplayer)
bindm_run("I", settings)
bind_run("ALT + Space", launcher)
bindm_run("V", clipboard)


-- Focus
bindm("Left", focus("left"))
bindm("Right", focus("right"))
bindm("Up", focus("up"))
bindm("Down", focus("down"))
bindm("BracketLeft", focus("left"))
bindm("BracketRight", focus("right"))

-- Move window
bindm("SHIFT + Left", move("left"))
bindm("SHIFT + Right", move("right"))
bindm("SHIFT + Up", move("up"))
bindm("SHIFT + Down", move("down"))

-- Mouse binds
bindm("mouse:272", disp.window.drag(), { mouse = true })
bindm("mouse:273", disp.window.resize(), { mouse = true })
bindm("R", disp.window.resize(), { mouse = true })

-- Kill
bindm_run("SHIFT + ALT + Q", "hyprctl kill")

-- Layout
bindm("SHIFT + Space", disp.window.float({ action = "toggle" }))
bindm("F", disp.window.fullscreen({ mode = "fullscreen" }))
bindm("ALT + F", disp.window.fullscreen({ mode = "maximized" }))

-- Programs
bindm_run("Return", terminal)
bindm_run("W", browser)
bindm_run("E", filemanager)

-- Audio / Media
bind("XF86AudioMute", exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, submap_universal = true })
bind("XF86AudioRaiseVolume", exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 2%+"),
	{ locked = true, submap_universal = true, repeating = true })
bind("XF86AudioLowerVolume", exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 2%-"),
	{ locked = true, submap_universal = true, repeating = true })

bind("XF86AudioNext", exec("playerctl next"), { locked = true, submap_universal = true })
bind("XF86AudioPlay", exec("playerctl play-pause"), { locked = true, submap_universal = true })
bind("XF86AudioPrev", exec("playerctl previous || playerctl position 0"), { locked = true, submap_universal = true })

-- Brightness
bind("XF86MonBrightnessUp", exec("brightnessctl set +2%"), { locked = true, submap_universal = true })
bind("XF86MonBrightnessDown", exec("brightnessctl set 2%-"), { locked = true, submap_universal = true })

-- Screenshots
bindm_run("SHIFT + S", screenshot.area)
bindm_run("S", screenshot.copy)
bindm_run("Print", screenshot.screen)
bindm_run("SHIFT + E", screenshot.edit)
bindm_run("T", screenshot.ocr)
bindm_run("C", "hyprpicker -a")

-- While Rhine's capture waits for you to pick, it leaves the keyboard with your window or panel and only
-- borrows these. Escape always gets out, even if Rhine is gone.
hl.define_submap("capture", function()
	bind("Escape", disp.global("rhine:capture-leave"))
	bind("Escape", disp.submap("reset"))
	bind("Return", disp.global("rhine:capture-all"))
	bind("Space", disp.global("rhine:capture-all"))
	bind("C", disp.global("rhine:capture-colour"))
end)

-- Workspaces
workspaces()

bind("ALT + Tab", focus("e+1"))
bindm_run("Tab", overview)
