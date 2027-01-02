# Rhine

A desktop shell for Hyprland in the look of the Rhine Lab login screen: open sky, frosted glass, contour lines, Bodoni numerals, and one blue that only ever means "on" or "here".

## Use it

| Command | What it does |
| --- | --- |
| `rhine use` | Switch to Rhine now and at every login |
| `rhine back` | Switch to Noctalia now and at every login |
| `rhine toggle PANEL` | `launcher`, `controls`, `session`, `observatory`, `walls`, `clipboard`, `overview` or `music` |
| `rhine capture MODE` | `area` to select and mark up, `copy`, `text`, or `screen` for all of it. While recording, any of them stops it |
| `rhine lock` | Lock the screen |
| `rhine edit FILE` | Mark up a picture |
| `rhine night`, `rhine dnd` | Night colours, do not disturb |
| `rhine wallpaper FILE` | Set the wallpaper |
| `rhine log` | What the last start printed |

`Alt+Space`, `Super+I`, `Super+Esc`, `Super+L`, `Super+V` and the screenshot keys work in both shells. `Super+Tab` is Rhine only. If Rhine fails to start, Noctalia comes up instead.

On the bar: left click opens, right click is the quick action (mute, do not disturb, tray menus), scroll changes volume and brightness. Click the clock for the observatory. In the launcher, type a sum or `20 mi to km` and press Enter to copy the answer. On the power screen, shut down, reboot and suspend count down from 5; the same key again skips the wait, and Esc cancels.

### Clipboard, `Super+V`

Type to search text, links, file names, apps and the words inside images. Tab changes the kind. Enter pastes, Shift+Enter only copies, Delete removes, Ctrl+P pins, Ctrl+E edits, Ctrl+O opens. The history is in `~/.local/share/rhine/clipboard`, readable by you alone, and takes in what clipse recorded while Rhine was not running. Copies a password manager marks as secret are not kept. Anything else you copy is.

### Overview, `Super+Tab`

Click a workspace or window to go there, drag a window to move it, middle click to close it, or type to find it. Arrows and Enter, and the number keys, do the same.

### Capture

`Super+Shift+S` select and mark up, `Super+S` select and copy, `Super+T` copy the text, `Super+Print` the whole screen. Drag an area, click a window or an open panel, or press Enter for everything; C copies the colour under the pointer. Open panels and menus stay in the picture, and your window keeps the keyboard until you start marking up.

V move, P pen, H highlight, A arrow, L line, R box, O ellipse, T text, N numbers, B pixelate, F backdrop. Scroll changes the thickness, Shift keeps lines straight and shapes even. Enter copies and saves, Ctrl+C copies, Ctrl+S saves. Right click the camera to record the computer's sound too.

### Lock screen, `Super+L`

Just type; each key adds a dot. Enter checks the password, Esc clears it. Suspend from the power screen locks first. Notifications are counted, not shown.

If the shell crashes behind it, the screen stays locked: Quickshell comes back to the same lock screen, and if it cannot, hyprlock takes over. If a right password is ever refused, switch to a text console with `Ctrl+Alt+F3`, log in and run `quickshell kill -p ~/.config/quickshell`. That hands the lock to hyprlock.

### Settings

The gear in the controls panel, `Super+I`, or `rhine toggle settings`. Everything takes effect at once, except how many copies the clipboard keeps, which counts from the next start.

Playing video and Stay awake hold off the lock, the dark screen and suspend. Once locked, they no longer keep the screen lit, but Stay awake still holds off suspend. Suspend is set to never until you choose a time.

The choices are kept in `~/.local/state/quickshell/by-shell/rhine/prefs.json`. You can edit that file while the shell runs. `services/Prefs.qml` lists every name, its default and what it takes.

### Lyrics

Click the song in the bar. Every player works. The words come from a `.lrc` file beside the song, Cider, LRCLIB, or NetEase, in that order; the last two are sent the title, artist, album and length. The microphone in the panel turns lyrics off. Words fill one by one only when the source times each word.

## Where things are

- `theme/` colours, fonts, sizes, corners and times. Start here to change the look.
- `components/` the parts. `Lens` is the glass every control is made of, `Track` is one lens that travels between controls, `Arrive` brings content in, in reading order.
- `modules/` the bar, panels, toasts, wallpaper, password dialog.
- `services/` sound, network, weather, notifications and the rest. `Ui.qml` knows which panel is open. Start apps with its `launch`, not `run`: `local/bin/rhine` gives the shell memory settings that apps should not inherit.
- `scripts/` the clipboard history and the lyrics finder.
- `shaders/lens.frag` the glass itself. After editing: `qsb --qt6 -o shaders/lens.frag.qsb shaders/lens.frag`

## Rules

- Nothing you can click has a flat fill. It is a `Lens`, or a row under a `Track`.
- No hard colours. Nothing is pure black, pure white or full-strength blue; take colours from `theme/Tone.qml`.
- Times, corners, text sizes and colours have names in `theme/Theme.qml`. Use those, not numbers. A new choice goes in `services/Prefs.qml` and gets a row in `modules/Settings.qml`.
- Make a new `IdleMonitor` for a new timeout, as `services/Idle.qml` does. Quickshell 0.3.2 goes deaf if one changes while it is on. They must also be gone before it quits, or it crashes.
- A list that scrolls goes in a `Porthole`, not `clip: true`, or the shadows of its rows are cut at the sides.
- Motion runs once, to lead the eye, then stops. Nothing animates while idle.
- Do not import `QtQuick.Layouts`. It was seen to crash Quickshell 0.3.2 on Qt 6.12.
- Only the password unlocks (`services/Lock.qml`). Never add an unlock to the IPC. Config changes are not picked up while locked, because a reload would forget the lock.
- Capture borrows its keys while you pick through the `capture` submap in `hypr/hyprland/keybinds.lua`. Keep the two in step.
- Hyprland blurs behind the panels (`rhine` in `hypr/hyprland/rules.lua`). Do not blur again in QML.

Art comes from the login theme in `/etc/nixos/modules/sddm-rhine-labs`. Bodoni Moda is under the SIL Open Font License. Icons are from Lucide (ISC).
