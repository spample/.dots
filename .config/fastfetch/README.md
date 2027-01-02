# Fastfetch views

Interactive Zsh loads `fastfetch.zsh` from this directory. To enable the views
in an existing shell, run `source ~/.config/fastfetch/fastfetch.zsh`.

| Command | Output |
| --- | --- |
| `ff` | Twelve system and hardware readings beside a random 17-row monster |
| `ff fgl` | Compact view with the original gold FGL logo |
| `fastfetch` | Full view with rotating artwork when there is room |
| `ffdebug` | Full data plus diagnostics, module errors, and ZRAM statistics |
| `ffprivate` | Screenshot view without account, network, Git, website, or artwork |
| `ffmh` | Full view with a random Monster Hunter icon |

The privacy view affects Fastfetch output only. Check the prompt, terminal
title and previous output before sharing. The existing `clear` alias prints
the full view. Use `command clear && ffprivate` for a fresh screenshot.

## Monster Hunter

New terminals run `ff`. Use `ff zinogre` or `ff gore magala` to choose a
specific monster. At 80 columns and 19 rows or larger, [the artwork](monsters/medium/)
is 34 columns wide and 17 rows tall. The header shows the monster's name,
class and position in this alphabetical collection. The diamonds below
the stats use colors sampled from the artwork.
Smaller windows use the [nine-row icons](monsters/compact/) and nine stats.
Below 64 columns the artwork hides. Memory and disk totals hide when
space is tight.

Run `ffmh pick` to search 252 monsters and variants with live previews in
`fzf`. Use the arrow keys to browse, Enter to select, or Esc to cancel.

- `ffmh gore magala` shows a specific monster with your full system info.
- `ffmh art brachydios` prints just the icon and its name.
- `ffmh list` lists the available names. Unique partial names also work.

Each full-size icon in [monsters](monsters/) is 48 columns by 24 rows and uses
truecolor ANSI escapes with Unicode block characters. Fastfetch places
the art on the left at 122 columns or wider and above the text otherwise.
You can also use a file directly with `cat ~/.config/fastfetch/monsters/rathalos.ans`.

The artwork is adapted from Capcom's Monster Hunter icons collected by
[CrimsonNynja](https://github.com/CrimsonNynja/monster-hunter-DB/tree/566883a729757a83b596b6ba9963132a9d19afca/icons).
[The index](monsters/index.json) records the source filename for each
monster. The [database license](monsters/LICENSE.txt) accompanies the collection.

## Customization

- Edit `config.jsonc` for shared rows and fallback colors. Keep comments on
  separate lines starting with `//`. Fastfetch with explicit CLI options
  bypasses the view generator so its normal options and presets still work.
- `views.py` uses Python 3 and reads Pywal's cached `colors.json` each run.
  It adjusts key colors for the background and chooses artwork from
  `~/.dots/ASCII-folder` at 124 columns or wider when the artwork fits.
  CPU temperature colors use 60 and 80 °C as display thresholds.
- `metrics.sh` reads battery capacity and ZRAM data from sysfs, the most
  recent completed full upgrade from the current Pacman log, and the
  branch and change count from `~/.dots`. Incident-free days are based
  on the root filesystem creation time.
