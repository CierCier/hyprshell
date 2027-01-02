# Rhine

A desktop shell for Hyprland, made with Quickshell.

Inspired from -> the art of Arknights and some graphic work from [Lens](https://x.com/lens_the_martyr).

![The observatory: a clock with moons for hands, the calendar, the song and the notifications](../../assets/rhine/clock.jpg)

## Use it

| Command | What it does |
| --- | --- |
| `rhine toggle PANEL` | `launcher`, `controls`, `settings`, `session`, `observatory`, `walls`, `clipboard`, `overview` or `music` |
| `rhine capture MODE` | `area` to select and mark up, `copy`, `text`, or `screen` for all of it. While recording, any of them stops it |
| `rhine lock` | Lock the screen |
| `rhine edit FILE` | Mark up a picture |
| `rhine night`, `rhine dnd` | Night colours, do not disturb |
| `rhine wallpaper FILE` | Set the wallpaper |
| `rhine log` | What the last start printed |


### Observatory

![The observatory in night colours](../../assets/rhine/night.jpg)

### Launcher, `Alt+Space`
![The launcher](../../assets/rhine/launcher.jpg)
Also supports math operations

### Controls, `Super+I`

<img src="../../assets/rhine/controls.jpg" width="480" alt="The controls panel">

### Clipboard, `Super+V`
just a simple clipboard. you can also search for text in images

![The clipboard history, with a colour open](../../assets/rhine/clipboard.jpg)

### Overview, `Super+Tab`

![Every workspace side by side](../../assets/rhine/overview.jpg)

### Capture

`Super+Shift+S` select and mark up, `Super+S` select and copy, `Super+T` copy the text, `Super+Print` the whole screen.

V move, P pen, H highlight, A arrow, L line, R box, O ellipse, T text, N numbers, B pixelate, F backdrop. Scroll changes the thickness, Shift keeps lines straight and shapes even. Enter copies and saves, Ctrl+C copies, Ctrl+S saves. Right click the camera to record the computer's sound too.

![An area marked up with a circle and an arrow](../../assets/rhine/capture.jpg)

### Lock screen, `Super+L`

![The lock screen](../../assets/rhine/lock.jpg)

### Settings

![The settings panel](../../assets/rhine/settings.jpg)

Stored in `~/.local/state/quickshell/by-shell/rhine/prefs.json`. You can edit that file while the shell runs. `services/Prefs.qml` lists every name, its default and what it takes.

### Lyrics

If the player provides an `.lrc` file beside the song it should work.
Also integrated with Cider(local) and LRCLIB, or NetEase, in that order.
LRCLIB and NetEase are are sent the title, artist, album and length for search results.

![The player, with the line being sung in blue](../../assets/rhine/music.jpg)

## Structure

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
- Motion runs once, to lead the eye, then stops. Nothing animates while idle, but for the hands of the clock.
- Do not import `QtQuick.Layouts`. It was seen to crash Quickshell 0.3.2 on Qt 6.12.
- Only the password unlocks (`services/Lock.qml`). Never add an unlock to the IPC. Config changes are not picked up while locked, because a reload would forget the lock.
- Capture borrows its keys while you pick through the `capture` submap in `hypr/hyprland/keybinds.lua`. Keep the two in step.
- Hyprland blurs behind the panels (`rhine` in `hypr/hyprland/rules.lua`). Do not blur again in QML.

## Credits

The sky is from *Lone Trail*, and the Rhine Lab mark is from Arknights; both belong to Hypergryph. Bodoni Moda is under the SIL Open Font License. Icons are from Lucide (ISC).

You might notice some resembelence to works of [Lens](https://x.com/lens_the_martyr). all rights belong to them for their designs
