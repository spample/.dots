#!/usr/bin/env bash
# Exercise the actual Rofi protocol with a private desktop and stubbed actions.
set -euo pipefail
backend=$1
testdir=$(mktemp -d)
trap 'rm -rf -- "$testdir"' EXIT
export HOME="$testdir" XDG_DATA_HOME="$testdir/data" XDG_DATA_DIRS="$testdir/system"
export XDG_STATE_HOME="$testdir/state" XDG_CACHE_HOME="$testdir/cache"
export PATH="$testdir/bin:$PATH" HYPRLAND_INSTANCE_SIGNATURE=mock
unset ROFI_RETV ROFI_INFO ROFI_DATA ROFI_INPUT
mkdir -p "$HOME/bin" "$XDG_DATA_HOME/applications" "$HOME/My Folder"

cat >"$HOME/bin/record" <<'END'
#!/bin/sh
if [ "$*" = "-j clients" ]; then
    echo '[{"class":"Sample","mapped":true,"title":"Example","address":"0xabc"}]'
else
    printf '%s\n' "$*" > "$HOME/call"
fi
END
chmod +x "$HOME/bin/record"
for tool in xdg-open wl-copy notify-send hyprctl; do
    ln -s record "$HOME/bin/$tool"
done
cat >"$XDG_DATA_HOME/applications/sample.desktop" <<'END'
[Desktop Entry]
Type=Application
Name=Sample & Test
Icon=sample
Exec=record launched
Actions=Play;
[Desktop Action Play]
Name=Play
Exec=record playing
END
printf '[Desktop Entry]\nType=Application\nName=Alpha\nExec=record alpha\n' \
    > "$XDG_DATA_HOME/applications/alpha.desktop"

query() { ROFI_RETV=2 ROFI_INPUT="$1" "$backend" > "$HOME/response"; }
expect() { grep -aFq -- "$1" "$HOME/response" || { echo "Expected $1" >&2; exit 1; }; }
check_call() {
    for ((i=0; i<50; ++i)); do
        if [[ -f $HOME/call && $(<"$HOME/call") == "$1" ]]; then return; fi
        sleep 0.01
    done
    echo "Missing action $1" >&2
    exit 1
}

"$backend" --refresh
index="$XDG_CACHE_HOME/rofi/apps"
"$backend" > "$HOME/response"
cmp "$index" "$HOME/response"
expect 'Sample &amp; Test'
ROFI_RETV=11 ROFI_INFO=sample.desktop "$backend" > "$HOME/response"
expect '★  Sample'
cmp "$index" "$HOME/response"
ROFI_RETV=10 ROFI_INFO=sample.desktop "$backend" > "$HOME/response"
expect 'Unpin from favorites'
expect 'Focus  ·  Example'
expect 'action:Play'
ROFI_RETV=1 ROFI_DATA=sample.desktop ROFI_INFO=pin "$backend" > "$HOME/response"
[[ ! -s "$XDG_STATE_HOME/rofi/favorites" ]]
ROFI_RETV=1 ROFI_DATA=sample.desktop ROFI_INFO=0xabc "$backend"
check_call 'dispatch hl.dsp.focus({ window = "address:0xabc" })'
ROFI_RETV=1 ROFI_DATA=sample.desktop ROFI_INFO=action:Play "$backend"
check_call playing
ROFI_RETV=1 ROFI_INFO=sample.desktop "$backend"
check_call launched
grep -qx sample.desktop "$XDG_STATE_HOME/rofi/recent"
grep -a '^[[:alpha:]]' "$index" | head -1 | grep -aq '^Sample'

query '= (3 + 4) * 2'; expect $'info\x1f14'
query '= 0.1 + 0.2'; expect $'info\x1f0.3'
query '= 7 % 3'; expect $'info\x1f1'
query '10 km to mi'; expect '6.21371192237334'
query '1 lb to oz'; expect $'info\x1f16'
query '2 h to min'; expect $'info\x1f120'
query '-40 C to F'; expect $'info\x1f-40'
for invalid in '= 1 / 0' '= 3.4.5' '= (1+2' '= foo()' '1 km to kg'; do
    query "$invalid"; expect 'Check the calculation or units'
done
query '#ff8040'; expect 'foreground="#ff8040"'
ROFI_RETV=1 ROFI_DATA=result ROFI_INFO=-40 "$backend"
check_call '-- -40'
query 'gh rofi & c++'; check_call 'https://github.com/search?q=rofi+%26+c%2B%2B'
query '~/My Folder'; check_call "$HOME/My Folder"

if [[ -r /usr/share/rofi-emoji/all_emojis.txt ]]; then
    ROFI_RETV=10 ROFI_INFO=🦄 "$backend" --emoji > "$HOME/response"
    expect 'pinned favorites'
    ROFI_RETV=1 ROFI_INFO=👩‍💻 "$backend" --emoji
    check_call '-- 👩‍💻'
    "$backend" --emoji > "$HOME/response"
    expect ' recent'
    ROFI_RETV=10 ROFI_INFO=🦄 "$backend" --emoji > "$HOME/response"
    [[ ! -s "$XDG_STATE_HOME/rofi/emoji/favorites" ]]
fi
