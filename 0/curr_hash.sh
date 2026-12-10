#!/bin/bash
# v.2026-12-10.006
# quick status: pool, hashrate, share count, age
# - FAST hardcopy capture: plain first (~0.6s), then -h (~1s)
# - Update screen: kill all existing before creating one

cd "${HOME}" || { echo -e "\e[91mcannot cd to HOME\e[0m"; exit 1; }

restart_screen() {
    local existing_pool=""
    if ls ~/*.pool >/dev/null 2>&1; then
        existing_pool=$(basename ~/*.pool)
        existing_pool=${existing_pool%.pool}
    fi
    if [ -z "$existing_pool" ] && [ -s ~/config.json ]; then
        existing_pool=$(jq -r '.pools[0].name // ""' ~/config.json 2>/dev/null)
    fi

    screen -ls 2>/dev/null | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit 2>/dev/null
    if screen -list 2>/dev/null | grep -q -i "CCminer"; then
        killall ccminer 2>/dev/null
        screen -ls 2>/dev/null | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit 2>/dev/null
        screen -wipe 1>/dev/null 2>&1
        if screen -list 2>/dev/null | grep -q -i "CCminer"; then
            killall screen 2>/dev/null
            screen -ls 2>/dev/null | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit 2>/dev/null
            screen -wipe 1>/dev/null 2>&1
            if screen -list 2>/dev/null | grep -q -i "CCminer"; then
                rm -rf $HOME/.screen/*
                screen -ls 2>/dev/null | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit 2>/dev/null
                screen -wipe 1>/dev/null 2>&1
            fi
        fi
    fi
    sleep 1
    screen -dmS CCminer 1>/dev/null 2>&1
    screen -S CCminer -X stuff "~/ccminer23 -c ./config.json\n" 1>/dev/null 2>&1
    screen -dmS Update 1>/dev/null 2>&1
    sleep 0.3
    screen -S Update -X stuff "~/ccupdate.sh; exit\n" 1>/dev/null 2>&1
    rm -f ~/*.pool
    [ -n "$existing_pool" ] && echo "$existing_pool" > ~/"${existing_pool}.pool"
    sleep 1
    screen -ls | sed -E "s/CCminer/\x1b[32m&\x1b[0m/g; s/Update/\x1b[36m&\x1b[0m/g" | tail -n +2 | head -n -1
}

merge_log_entries() {
    awk '
    BEGIN { buffer = "" }
    /^\[[0-9]{4}-[0-9]{2}-[0-9]{2}/ {
        if (buffer != "") print buffer
        buffer = $0
        next
    }
    {
        if ($0 ~ /[0-9]+(\.[0-9]+)?[[:space:]]*[kKMGT]?H\/s/ || $0 ~ /stratum\+tcp:\/\//) {
            buffer = buffer $0
        } else {
            buffer = buffer " " $0
        }
    }
    END { if (buffer != "") print buffer }
    ' "$1" > "$2"
}

get_last_share() {
    grep -E "accepted.*(yes|boooo)[[:space:]]*[\!]?" "$1" | tail -n 1
}

extract_hashrate() {
    local line="$1"
    local raw mhs num
    raw=$(echo "$line" | grep -oE '[0-9]+(\.[0-9]+)?[[:space:]]*[kKMGT]?H/s' | head -1 | tr -d ' ')
    [ -z "$raw" ] && { echo ""; return; }
    num=${raw%%[kKMGT]*H/s}
    case "$raw" in
        *kH/s) mhs=$(awk -v n="$num" 'BEGIN{printf "%.5f", n/1000}') ;;
        *MH/s) mhs=$(awk -v n="$num" 'BEGIN{printf "%.5f", n}') ;;
        *GH/s) mhs=$(awk -v n="$num" 'BEGIN{printf "%.2f", n*1000}') ;;
        *TH/s) mhs=$(awk -v n="$num" 'BEGIN{printf "%.0f", n*1000000}') ;;
        *H/s)  mhs=$(awk -v n="$num" 'BEGIN{printf "%.8f", n/1000000}') ;;
        *)     mhs="" ;;
    esac
    echo "${mhs}|${raw}"
}

show_pool() {
    local pool=""
    if ls ~/*.pool >/dev/null 2>&1; then
        pool=$(basename ~/*.pool)
        pool=${pool%.pool}
    fi
    if [ -z "$pool" ] && [ -s ~/config.json ]; then
        pool=$(jq -r '.pools[0].name // ""' ~/config.json 2>/dev/null)
    fi
    echo "$pool"
}

# FAST hardcopy: plain first (~0.6s), then -h (~1s), max ~1.6s total
capture_hardcopy() {
    local dest="$1"
    local tmpfile i

    # attempt 1: plain hardcopy (current view, fast)
    for i in 1 2 3; do
        tmpfile="$HOME/.hc_a$$_${i}_$RANDOM.tmp"
        rm -f "$tmpfile"
        screen -S CCminer -X hardcopy "$tmpfile" 2>/dev/null
        sleep 0.2
        if [ -s "$tmpfile" ]; then
            mv -f "$tmpfile" "$dest"
            return 0
        fi
        rm -f "$tmpfile"
    done

    # attempt 2: hardcopy -h (scrollback)
    for i in 1 2; do
        tmpfile="$HOME/.hc_b$$_${i}_$RANDOM.tmp"
        rm -f "$tmpfile"
        screen -S CCminer -X hardcopy -h "$tmpfile" 2>/dev/null
        sleep 0.5
        if [ -s "$tmpfile" ]; then
            mv -f "$tmpfile" "$dest"
            return 0
        fi
        rm -f "$tmpfile"
    done

    return 1
}

# =====================================================================
# 1) CCminer running?
if ! screen -list 2>/dev/null | grep -q "CCminer" || ! pgrep -f "ccminer" >/dev/null 2>&1; then
    echo -e "\e[91mNo WORKING ccminer -> restart\e[0m"
    restart_screen
fi

# 2) ccupdate.sh running? Kill all Update screens before creating one
if ! pgrep -f "ccupdate.sh" >/dev/null 2>&1; then
    echo -e "\e[93mNo WORKING ccupdate -> restarting Update screen\e[0m"
    screen -ls 2>/dev/null | grep -oP '^\s*\K[0-9]+(?=\.Update)' | xargs -I {} screen -X -S {} quit 2>/dev/null
    sleep 1
    screen -wipe 1>/dev/null 2>&1
    screen -dmS Update 1>/dev/null 2>&1
    sleep 0.3
    screen -S Update -X stuff "~/ccupdate.sh; exit\n" 1>/dev/null 2>&1
fi

# 3) capture CCminer output
hardcopy="$HOME/screen_hardcopy"
merged_hardcopy="$HOME/merged_screen_hardcopy"
rm -f "$hardcopy" "$merged_hardcopy"
if ! capture_hardcopy "$hardcopy"; then
    echo -e "\e[93mEmpty CCminer output - wait a moment\e[0m"
    exit 0
fi
merge_log_entries "$hardcopy" "$merged_hardcopy"

# 4) pool
pool_name=$(show_pool)
if [ -n "$pool_name" ]; then
    printf '\e[93mPool       :\e[92m %s\e[0m\n' "$pool_name"
else
    echo -e "\e[93mPool       :\e[91m unknown\e[0m"
fi

# 5) last share / summary / start time
last_line=$(get_last_share "$merged_hardcopy")
if [[ -n "$last_line" ]]; then
    hr=$(extract_hashrate "$last_line")
    MHS="${hr%%|*}"
    RAW="${hr##*|}"
    counts=$(echo "$last_line" | grep -oE 'accepted:[[:space:]]*[0-9]+/[0-9]+' | head -1 | sed 's/accepted:[[:space:]]*//')
    FTIME=$(echo "$last_line" | grep -oE '\[[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\]' | head -1 | tr -d '[]')
    if [[ -n "$FTIME" ]]; then
        FTIME_TS=$(date -d "$FTIME" +%s 2>/dev/null)
        if [[ -n "$FTIME_TS" ]]; then
            DIFF=$(( $(date +%s) - FTIME_TS ))
            [ -n "$MHS" ] && printf '\e[93mcMHS       :\e[92m %-10s' "$MHS" || printf '\e[93mcMHS       :\e[91m ?         '
            [ -n "$RAW" ] && printf '\e[0m(%s)' "$RAW"
            [ -n "$counts" ] && printf '  \e[93mshares:\e[92m %s' "$counts"
            printf '  \e[93mfound before:\e[92m %d\e[93m h \e[92m%d\e[93m m\e[92m %d\e[93m s\e[0m\n' \
                $((DIFF/3600)) $(((DIFF%3600)/60)) $((DIFF%60))
        fi
    fi
else
    summary_line=$(grep -E "Summary:.*H/s" "$merged_hardcopy" | tail -1)
    if [[ -n "$summary_line" ]]; then
        hr=$(extract_hashrate "$summary_line")
        MHS="${hr%%|*}"
        RAW="${hr##*|}"
        [ -n "$MHS" ] && printf '\e[93mSummary    :\e[92m %-10s \e[0m(%s)\n' "$MHS" "$RAW"
    fi
    pid=$(pgrep -f "ccminer23" | head -1)
    if [ -n "$pid" ] && [ -d "/proc/$pid" ]; then
        started_ts=$(stat -c %Y "/proc/$pid" 2>/dev/null)
        if [ -n "$started_ts" ]; then
            DIFF=$(( $(date +%s) - started_ts ))
            printf '\e[93mcMHS       :\e[91m none       \e[93mmining started:\e[92m %d\e[93m h \e[92m%d\e[93m m\e[92m %d\e[93m s ago\e[0m\n' \
                $((DIFF/3600)) $(((DIFF%3600)/60)) $((DIFF%60))
        else
            echo -e "\e[93mNo mining data found!\e[0m"
        fi
    else
        echo -e "\e[93mNo mining data found!\e[0m"
    fi
fi
