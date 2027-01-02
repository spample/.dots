#!/bin/sh
# Extra values that Fastfetch doesn't expose as module fields.
case "$1" in
    health)
        for battery in /sys/class/power_supply/BAT*; do
            for unit in energy charge; do
                full="$battery/${unit}_full"
                [ -r "$full" ] && [ -r "${full}_design" ] || continue
                awk 'NR == 1 { full = $1 }
                     NR == 2 && $1 > 0 { printf "%.1f%% of design capacity\n", 100 * full / $1 }' \
                    "$full" "${full}_design"
                break
            done
        done
        ;;
    update)
        # A sync or a cancelled upgrade alone doesn't count.
        awk '/\[PACMAN\] Running / { upgrade = 0 }
             /\[PACMAN\] starting full system upgrade/ { upgrade = 1 }
             /\[ALPM\] transaction completed/ && upgrade {
                 last = substr($1, 2, 10)
                 upgrade = 0
             }
             END {
                 if (!last) exit
                 day = last
                 gsub(/-/, " ", day)
                 today = strftime("%Y %m %d", systime())
                 days = (mktime(today " 00 00 00", 1) - mktime(day " 00 00 00", 1)) / 86400
                 if (days == 0) print last " (today)"
                 else printf "%s (%d day%s ago)\n", last, days, days == 1 ? "" : "s"
             }' /var/log/pacman.log 2>/dev/null
        ;;
    dots)
        git --no-optional-locks -C "$HOME/.dots" status --porcelain=v1 --branch 2>/dev/null |
            awk 'NR == 1 { branch = substr($0, 4); sub(/\.\.\..*/, "", branch) }
                 END {
                     if (NR == 1) print branch " · clean"
                     if (NR > 1) printf "%s · %d change%s\n", branch, NR-1, NR == 2 ? "" : "s"
                 }'
        ;;
    zram)
        for stats in /sys/block/zram*/mm_stat; do
            [ -r "$stats" ] || continue
            awk 'function size(n) {
                     return n < 1048576 ? sprintf("%.0f KiB", n / 1024) : sprintf("%.1f MiB", n / 1048576)
                 }
                 { print size($1) " data · " size($3) " RAM" }' "$stats"
        done
        ;;
esac
