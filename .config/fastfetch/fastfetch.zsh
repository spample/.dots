# Source from interactive Zsh. Keep Fastfetch's own options and presets available.
_fastfetch_view() {
    local view=$1 config
    shift
    config=$(python3 "${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/views.py" \
        "$view" "${COLUMNS:-80}" "${LINES:-24}") || return 1
    command fastfetch -c - "$@" <<< "$config"
}

fastfetch() {
    if (( $# )); then
        command fastfetch "$@"
    else
        _fastfetch_view full
    fi
}

ff()        { _fastfetch_view "compact:$*" }
ffdebug()   { _fastfetch_view debug --show-errors }
ffprivate() { _fastfetch_view private }

ffmh() {
    local root="${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch" choice="$*"
    case "$1" in
        list) print -rl -- "$root"/monsters/*.ans(N:t:r); return ;;
        pick)
            choice=$(cd "$root/monsters" && print -rl -- *.ans(N:r) |
                env -u NO_COLOR fzf --prompt='Monster > ' --preview='cat -- {}.ans' \
                    --preview-window='right,52,noborder,<76(up,24,noborder)') || return
            ;;
        art) shift; python3 "$root/views.py" art "$@"; return ;;
    esac
    _fastfetch_view "monster:$choice" --pipe false
}
