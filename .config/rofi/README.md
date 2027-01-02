# Rofi

**Super + Space** runs `~/.config/rofi/menu`. Type part of an app name,
use the arrow keys to select a match, then press Enter. Escape closes the menu.
Click a tab or use Ctrl+Tab to cycle through Apps, Run, Files and Windows.

## Emoji picker

Press **Super + Shift + E** or run `~/.config/rofi/emoji`. Search by partial
name or keyword, move with the arrow keys and press Enter to copy. Paste
with your application's usual shortcut. Escape closes without copying.

**Alt + P** or **F3** pins or unpins the selected emoji. Pins appear first,
then the last 24 distinct selections. Search for `pinned` or `recent` to
filter them. State lives under `~/.local/state/rofi/emoji` by default.

The C++ picker reads the `rofi-emoji` database on demand. Its grid uses
`emoji.rasi`, Noto Sans and Noto Color Emoji. Clipboard copying uses
`wl-copy`. The Apps launcher never loads the emoji database.

## Apps

Press **Shift+Enter** or **F2** on an app for its desktop actions. This menu
also lists open Hyprland windows when their class matches the desktop ID or
StartupWMClass. Enter on an app launches it normally.

**Alt+P** or **F3** toggles a favorite. Stars appear first, followed by the
last 20 launches, your previous Rofi ranking and the remaining apps.
Favorites and recent launches live under `$XDG_STATE_HOME/rofi` (normally
`~/.local/state/rofi`). They stay out of the dotfiles.

Type a query in Apps and press Enter. Calculations, conversions and swatches
stay local. Press Enter on the result to copy it, or select Back to return.

| Input | Result |
| --- | --- |
| `= (12 + 3) * 4` | Basic arithmetic with +, -, *, / and % |
| `10 km to mi`, `72 f to c` | Length, mass, time or temperature conversion |
| `#ff8040` | Color swatch and hex code |
| `~/Documents` | Open an existing directory in the file manager |
| `g linux`, `yt jazz`, `gh rofi` | Open Google, YouTube or GitHub search in your browser |
| `?` | Show examples in the footer |

Web prefixes take priority over app matches. Only submitting a search opens
a browser. Use the Run tab for commands.

## Building the C++23 backend

Hyprland runs `menu --refresh` at login. It compiles the backend on first
use and when the sources change. Super+Space never invokes the compiler.
If the binary is missing or a cache rebuild fails, the launcher uses
Rofi's standard drun mode.

On Arch the build needs `base-devel`, `cmake`, `glib2`, `json-glib` and
`mpdecimal`. To rebuild after editing the sources and run the tests, use

```bash
cd ~/.config/rofi
./menu --build
ctest --test-dir backend/build --output-on-failure
```

CMake writes the executable to `backend/build/rofi-apps`. Git ignores the
build directory. The tests use temporary desktop entries and mock commands
for the browser, clipboard and Hyprland.

## Configuration

- `backend/src/main.cpp` handles Rofi events and formats the menu rows.
  Clipboard results use `wl-copy` from `wl-clipboard`.
- `backend/src/applications.cpp` manages desktop entries, favorites and history.
- `backend/src/windows.cpp` finds and focuses Hyprland windows.
- `backend/src/queries.cpp` defines search prefixes, arithmetic and supported units.
- Hyprland applies blur and a 96% pop-in to Rofi in
  `../hypr/conf/windowrules.lua`. Replace the Rofi rule's `animation` line
  with `no_anim = true,` to disable motion. In `../hypr/conf/animations.lua`,
  Rofi temporarily uses a 160 ms entrance and 70 ms fade-in. The shared
  layer timing returns to 800 ms after each transition or as soon as another
  layer starts a transition in the same direction.
- `config.rasi` sets the modes, search behavior and icon theme.
- `menu.rasi` defines the shared layout and fallback colors.
- `menu` reads Pywal's `wal/colors` from the cache directory each time it
  opens. Colors 0 and 7 set the background and text. Translucent shades of
  7 define the search field and divider. Colors 4 and 6 form the gradient
  across the search field and selected row. The launcher shows tabs while standalone pickers keep
  their own prompt.

Use the wrapper for live colors. Direct `rofi` calls use the fallback palette
unless they supply their own theme.

## Startup speed

Hyprland runs `~/.config/rofi/menu --refresh` at login to build the app list
in `$XDG_CACHE_HOME/rofi/apps` (normally `~/.cache/rofi/apps`). Opening the
launcher reads that list directly. Pinning or launching an
app updates the saved order and rebuilds the list.

If the cache is missing or the desktop entries have changed, the next launch
rebuilds it before opening. Run `~/.config/rofi/menu --refresh` manually to
force a refresh, for example after changing the session language.

## Adding a picker

Pass Rofi options to the same command. For a script that selects from a list,
send one label per line and handle cancellation before taking any action.

```bash
choice=$(printf '%s\n' 'First' 'Second' | \
    ~/.config/rofi/menu -dmenu -no-custom -no-show-icons -p 'Choose' \
    -theme-str 'listview { lines: 2; }') || exit 0
printf '%s\n' "$choice"
```

For a plugin, pass `-modes NAME -show NAME` instead. Keep any action logic
in the picker script so the launcher stays independent of plugin dependencies.

The original setup is archived in `backup/` and the previous backend in
`backup/python/`. These scripts still reference their original paths.
