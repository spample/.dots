"""Build a Fastfetch config on stdout without modifying the shared JSONC file."""

import json
import os
import random
import re
import sys
from pathlib import Path

HOME = Path.home()
ART = HOME / ".dots/ASCII-folder"
WAL = Path(os.getenv("XDG_CACHE_HOME") or HOME / ".cache") / "wal/colors.json"
MONSTERS = Path(__file__).with_name("monsters")


def monster(query):
    catalog = json.loads((MONSTERS / "index.json").read_text())
    key = re.sub(r"[ _]+", "-", query.lower().strip().replace("'", ""))
    if key in ("", "random"):
        key = random.choice(list(catalog))
    if key not in catalog:
        matches = [k for k in catalog if key in k]
        if len(matches) != 1:
            hint = ", ".join(matches[:8]) or "Try ffmh pick or ffmh list."
            sys.exit(f"Choose a monster: {hint}")
        key = matches[0]
    name, _, kind = catalog[key]
    number = list(catalog).index(key) + 1
    caption = f"{kind}  ·  {number:03} / {len(catalog)}"
    return name, MONSTERS / f"{key}.ans", caption


def palette():
    """Keep the wallpaper hues, lifting dark accents on dark backgrounds."""
    try:
        wal = json.loads(WAL.read_text())

        def rgb(value):
            r, g, b = bytes.fromhex(value.removeprefix("#"))
            return r, g, b

        background = rgb(wal["special"]["background"])
        target = 255 if sum(background) < 384 else 0

        def accent(index):
            color = rgb(wal["colors"][f"color{index}"])
            return "#" + "".join(f"{round(c * 0.6 + target * 0.4):02x}" for c in color)

        return {
            key: accent(n)
            for key, n in (
                ("#f6ff45", 4),
                ("#80aaff", 6),
                ("#e69aff", 1),
                ("#32fa3c", 2),
            )
        }
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        return {}


def choose_logo(config, columns, lines):
    # Reserve 70 columns for the longest row and four for Fastfetch padding.
    choices = []
    if columns >= 124:
        for name in ("FGL_logo.ans",):
            path = ART / name
            try:
                artwork = path.read_text()
            except (OSError, UnicodeError):
                continue
            rows = re.sub(r"\x1b\[[0-9;]*m", "", artwork).splitlines()
            if rows and len(rows) + 2 <= lines and max(map(len, rows)) + 74 <= columns:
                choices.append(path)
    if choices:
        config["logo"]["source"] = str(random.choice(choices))
    else:
        config["logo"] = {"type": "none"}


def compact(modules, *, expanded=False):
    labels = {
        "os": " Distro",
        "kernel": " Kernel",
        "shell": " Shell",
        "wm": " WM",
        "uptime": " Uptime",
        "cpu": "󰻠 CPU",
        "gpu": "󰻑 GPU",
        "display": "󰍹 Display",
        "memory": "󰾆 Memory",
        "disk": "󰋊 Disk (/)",
        "powerprofile": "󰠠 Power",
        "battery": " Battery",
    }
    # The incident counter also uses the disk module.
    by_type = {
        m["type"]: m
        for m in modules
        if isinstance(m, dict) and "{days}" not in m.get("format", "")
    }
    by_type["cpu"] = dict(by_type["cpu"], format="{name}  {temperature}")
    return [
        dict(by_type[t], key=label.ljust(10))
        for t, label in labels.items()
        if expanded or t not in ("shell", "gpu", "display")
    ]


def monster_panel(modules, name, caption, artwork, width):
    """Fill the 17-row artwork height with two groups of system readings."""
    gold = "\033[1;38;2;255;215;128m"
    muted = "\033[38;2;149;164;183m"
    reset = "\033[0m"

    def line(text, color=muted):
        return {"type": "custom", "format": color + text + reset}

    def section(label):
        return line(f"─╴{label}╶".ljust(width - 1, "─") + "◇")

    # Use the icon's own colors, sampled from dark to light.
    colors = re.findall(r"[34]8;2;(\d+);(\d+);(\d+)", artwork.read_text())
    rgb = sorted([tuple(map(int, c)) for c in colors], key=sum)
    sample = [rgb[round((len(rgb) - 1) * p)] for p in (0.25, 0.55, 0.8, 0.97)]
    gems = " ".join(f"\033[38;2;{r};{g};{b}m◆" for r, g, b in sample + sample[-2::-1])
    footer = "  ◆ ◆ ◆ ◆ ◆ ◆ ◆  ".center(width, "─").replace(
        "◆ ◆ ◆ ◆ ◆ ◆ ◆", gems + muted
    )
    stats = compact(modules, expanded=True)
    return [
        line(f"╸ ◆  {name}  ◆ ╺".center(width, "━"), gold),
        line(caption.center(width)),
        section("SYSTEM"),
        *stats[:5],
        section("HARDWARE"),
        *stats[5:],
        line(footer),
    ]


def private(modules):
    # Only include known non-identifying modules. Never run custom shell commands.
    safe = {
        "os",
        "kernel",
        "packages",
        "disk",
        "shell",
        "wm",
        "theme",
        "icons",
        "terminal",
        "host",
        "bios",
        "cpu",
        "gpu",
        "display",
        "memory",
        "swap",
        "uptime",
        "powerprofile",
        "battery",
    }
    rows = []
    for m in modules:
        if m == "break":
            if rows and rows[-1] != "break":
                rows.append(m)
            continue
        if m["type"] not in safe:
            continue
        if m["type"] in ("terminal", "battery"):
            m["key"] = m["key"].replace("├", "└")
        rows.append(m)
    return [modules[0], *rows, modules[-1]]


def diagnostics():
    def row(kind, label, **options):
        return dict(type=kind, key=label.ljust(18), keyColor="#80aaff", **options)

    return [
        "break",
        row("version", " DIAGNOSTICS"),
        row("initsystem", "│ ┌ Init"),
        row("board", "│ ├ Board"),
        row("cpuusage", "│ ├ CPU load", format="{avg-bar} {avg}"),
        row("loadavg", "│ ├ Load averages"),
        row("processes", "│ ├ Processes"),
        row("gpu", "│ ├ GPU driver", format="{driver}"),
        row("physicalmemory", "│ ├ RAM module"),
        row("physicaldisk", "│ ├ Storage", format="{name} · {size}"),
        row(
            "command",
            "│ ├ ZRAM",
            text='sh "${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/metrics.sh" zram',
        ),
        row("battery", "│ └ Charge cycles", format="{cycle-count}"),
    ]


def build(mode, columns, lines):
    columns = columns or 80
    lines = lines or 24
    mode, _, query = mode.partition(":")
    source = Path(__file__).with_name("config.jsonc").read_text()
    config = json.loads(re.sub(r"(?m)^\s*//.*$", "", source))
    modules = config["modules"]
    if mode == "compact":
        modules = compact(modules)
    elif mode == "private":
        modules = private(modules)
    elif mode == "debug":
        modules[-1:-1] = diagnostics()

    if mode == "full":
        choose_logo(config, columns, lines)
    elif mode == "monster":
        name, artwork, _ = monster(query)
        config["logo"] = {
            "type": "file-raw",
            "source": str(artwork),
            "position": "left" if columns >= 122 else "top",
        }
        modules.insert(
            1,
            {
                "type": "custom",
                "key": "MONSTER".ljust(18),
                "keyColor": "#ffd75f",
                "format": name,
            },
        )
    elif mode == "compact" and columns >= 64:
        fgl = Path(__file__).with_name("FGL_small.txt")
        artwork = fgl
        width, gap = 18, 3
        if query.lower() != "fgl" and (MONSTERS / "index.json").is_file():
            name, full_size, caption = monster(query)
            small = MONSTERS / "compact" / full_size.name
            medium = MONSTERS / "medium" / full_size.name
            if columns >= 80 and lines >= 19 and medium.is_file():
                artwork = medium
                width, gap = 34, 3 if columns >= 90 else 2
                panel_width = min(columns - width - gap, 54)
                modules = monster_panel(
                    config["modules"], name, caption, artwork, panel_width
                )
            elif small.is_file():
                artwork = small
        config["logo"] = {
            "type": "file" if artwork == fgl else "file-raw",
            "source": str(artwork),
            "position": "left",
            "padding": {"right": gap},
            "printRemaining": False,
            "color": {"1": "#ffd75f"},
        }
        # Keep the short memory and disk formats when space is tight.
        if columns - width - gap < 53:
            columns -= width + gap
    else:
        config["logo"] = {"type": "none"}

    colors = palette()
    if mode == "full" and config["logo"]["type"] == "file":
        config["logo"]["color"] = {"1": colors.get("#e69aff", "#fa3250")}
    if columns < 62:
        config["display"]["bar"]["width"] = 6
    for m in modules:
        if m == "break":
            continue
        if "keyColor" in m:
            m["keyColor"] = colors.get(m["keyColor"], m["keyColor"])
        if m["type"] == "swap":
            devices = Path("/proc/swaps").read_text().splitlines()[1:]
            if devices and all(line.startswith("/dev/zram") for line in devices):
                m["key"] = "│ ├󰓡 Swap (ZRAM)".ljust(18)
        if columns < 70:
            if m["type"] == "custom" and "" in m["format"]:
                dots = m["format"].split("  ")
                m["format"] = "  ".join(dots[: max(1, (columns + 2) // 3)]) + "\033[0m"
            if m["type"] == "cpu":
                m["format"] = "{name}  {temperature}"
            if m["type"] == "physicalmemory":
                m["format"] = "{size} · {type}-{running-speed}"
        if columns < 60:
            if "key" in m and mode != "compact":
                m["key"] = m["key"].rstrip().replace("Kitty Font", "Font")
            if m["type"] == "theme":
                m["format"] = "{theme1}"
            if m["type"] in ("memory", "swap"):
                m["format"] = "{percentage-bar} {percentage}  {used}"
            if m["type"] == "disk" and "{size-used}" in m["format"]:
                m["format"] = "{size-percentage-bar} {size-percentage}  {size-used}"
    config["modules"] = modules
    return config


if __name__ == "__main__":
    if sys.argv[1] == "art":
        name, artwork, _ = monster(" ".join(sys.argv[2:]))
        print(artwork.read_text(), end="")
        print(name.center(48))
    else:
        json.dump(build(sys.argv[1], int(sys.argv[2]), int(sys.argv[3])), sys.stdout)
