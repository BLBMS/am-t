#!/bin/bash
# v.2026-12-09
# modified for screen instead of tmux
# - pool check against config.json (authoritative, not stale all.pools)
# - pool comparison uses NAME + HOST:PORT (distinguishes FR vs FR_SOLO)
# - local *.threads / *.priority files override THREADS / PRIORITY in config
# - update.list check every 6h (00/06/12/18) + on first tick
# - safe pool change: rebuild config.json, update all.pools, .pool, restart CCminer

iter=1
MAX_DIFF_M=5
GITHUB="https://raw.githubusercontent.com/BLBMS/am-t/moje/0"
timeout1="1000"
timeout2="500"
timelimit="1000"

ip=$(ifconfig 2>/dev/null | grep -oP 'inet \K[\d.]+(?=\s)' | grep -v '127.0.0.1')
ime_iz_ww=$(basename ~/*.ww 2>/dev/null)
DELAVEC=${ime_iz_ww%.ww}

SELF_MD5=$(md5sum "$0" 2>/dev/null | awk '{print $1}')
START_MD5=$(md5sum ~/start.sh 2>/dev/null | awk '{print $1}')

# --- združi prelomljene vrstice v hardcopy ---
merge_log_entries() {
    awk '
    BEGIN { buffer = "" }
    /^\[[0-9]{4}-[0-9]{2}-[0-9]{2}/ {
        if (buffer != "") print buffer
        buffer = $0
        next
    }
    {
        if ($0 ~ /[0-9]+\.[0-9]+ [k]?H\/s/ || $0 ~ /stratum\+tcp:\/\//) {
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
# --- prenesi pool.json; pripravi NEW_POOLS (name host:port), NEW_ORDERS, NEW_NAME1 ---
load_pool_json() {
    rm -f ~/pool.json
    wget -q "$GITHUB/pool.json" -O ~/pool.json 2>/dev/null
    [ -s ~/pool.json ] || return 1
    local max_order
    max_order=$(jq -r '[.[]|select(.order!="0" and .order!=null)|(.order|tonumber? // 0)]|max' ~/pool.json 2>/dev/null)
    if [ -z "$max_order" ] || [ "$max_order" = "null" ] || [ "$max_order" -lt 1 ]; then
        return 1
    fi
    NEW_POOLS=""
    NEW_ORDERS=""
    NEW_NAME1=""
    USER1=""
    PASS1=""
    local i name pool user pass
    for ((i=1; i<=max_order; i++)); do
        name=$(jq -r --argjson i "$i" '.[]|select((.order|tonumber? // -1)==$i)|.name' ~/pool.json 2>/dev/null | head -1)
        pool=$(jq -r --argjson i "$i" '.[]|select((.order|tonumber? // -1)==$i)|.pool' ~/pool.json 2>/dev/null | head -1)
        user=$(jq -r --argjson i "$i" '.[]|select((.order|tonumber? // -1)==$i)|.user' ~/pool.json 2>/dev/null | head -1)
        pass=$(jq -r --argjson i "$i" '.[]|select((.order|tonumber? // -1)==$i)|.pass' ~/pool.json 2>/dev/null | head -1)
        [ -z "$name" ] && continue
        NEW_POOLS+="${name} ${pool}"$'\n'
        if [ "$i" -eq 1 ]; then
            NEW_NAME1="$name"
            USER1="$user"
            PASS1="$pass"
            NEW_ORDERS+=$(printf '{"name":"%s","url":"stratum+tcp://%s","timeout":%s,"disabled":0}' "$name" "$pool" "$timeout1")
        else
            NEW_ORDERS+=$(printf '{"name":"%s","url":"stratum+tcp://%s","timeout":%s,"time-limit":%s,"disabled":0}' "$name" "$pool" "$timeout2" "$timelimit")
        fi
        [ "$i" -lt "$max_order" ] && NEW_ORDERS+=","
    done
    NEW_POOLS="${NEW_POOLS%$'\n'}"
    [ -n "$NEW_NAME1" ] || return 1
    return 0
}

# --- rebuild config.json iz config_orders.json predloge (z lokalnimi .threads / .priority) ---
build_config() {
    local th prio vf tval pval
    rm -f ~/config_orders.json
    wget -q "$GITHUB/config_orders.json" -O ~/config_orders.json 2>/dev/null
    [ -s ~/config_orders.json ] || return 1

    # THREADS: ~/N.threads, privzeto 8
    th=8
    for vf in ~/*.threads; do
        [ -f "$vf" ] || continue
        tval=$(basename "$vf" .threads)
        [[ "$tval" =~ ^[0-9]+$ ]] && th=$tval
        break
    done

    # PRIORITY: ~/N.priority, privzeto 1
    prio=1
    for vf in ~/*.priority; do
        [ -f "$vf" ] || continue
        pval=$(basename "$vf" .priority)
        [[ "$pval" =~ ^[0-9]+$ ]] && prio=$pval
        break
    done

    sed -i "s#THREADS#$th#g; s#PRIORITY#$prio#g; s#ORDERS#$NEW_ORDERS#g; s#USER#$USER1#g; s#DELAVEC#$DELAVEC#g; s#PASS#$PASS1#g" ~/config_orders.json
    rm -f ~/config.json
    jq . ~/config_orders.json > ~/config.json 2>/dev/null || return 1
    [ -s ~/config.json ] && return 0
    return 1
}

restart_ccminer_screen() {
    screen -S CCminer -X quit 2>/dev/null
    sleep 1
    pkill -9 ccminer 2>/dev/null
    sleep 1
    screen -dmS CCminer bash -c "~/ccminer23 -c ~/config.json"
}

check_update_list() {
    [ -f ~/update.list ] && mv -f ~/update.list ~/update.old
    rm -f ~/update.list
    wget -q "$GITHUB/update.list" -O ~/update.list 2>/dev/null
    if [ ! -s ~/update.list ]; then
        [ -f ~/update.old ] && mv -f ~/update.old ~/update.list
        return 1
    fi
    if [ ! -f ~/update.old ]; then
        rm -f ~/update.old
        return 0
    fi
    if diff -q ~/update.list ~/update.old >/dev/null 2>&1; then
        rm -f ~/update.old
        return 1
    fi
    rm -f ~/update.old
    return 0
}

run_updates() {
    echo -e "\e[0;94mupdate.list changed -> running update.sh\e[0m"
    bash ~/update.sh
    local new_self_md5 new_start_md5
    new_self_md5=$(md5sum "$0" 2>/dev/null | awk '{print $1}')
    new_start_md5=$(md5sum ~/start.sh 2>/dev/null | awk '{print $1}')
    if [ -n "$new_start_md5" ] && [ "$new_start_md5" != "$START_MD5" ]; then
        echo -e "\e[0;92mstart.sh updated -> full restart via start.sh\e[0m"
        local restart_log="$HOME/restart.log"
        { echo ""; echo "===== $(date '+%Y-%m-%d %H:%M:%S') restart triggered by update ====="; } >> "$restart_log"
        rm -f ~/*.pool
        pkill -9 ccminer 2>/dev/null
        sleep 1
        nohup bash -c "sleep 2; exec ~/start.sh" </dev/null >> "$restart_log" 2>&1 &
        exit 0
    fi
    if [ -n "$new_self_md5" ] && [ "$new_self_md5" != "$SELF_MD5" ]; then
        echo -e "\e[0;92mccupdate.sh updated -> re-exec\e[0m"
        exec bash "$0"
    fi
}

# =====================================================================
echo -e "\e[96m== $(date '+%Y.%m.%d %H:%M:%S') == ($iter) ==\e[0m"

while true; do
    sleep $((60 - $(date +%s) % 60))
    current_minute=$(date +%M)
    current_second=$(date +%S)
    current_hour=$(date +%H)

    if [[ "$current_minute" == "00" && "$current_second" -le "3" ]]; then
        echo -e "\e[96m== $(date '+%Y.%m.%d %H:%M:%S') == ($iter) ==\e[0m"

        # ---------- 1) UPDATE.LIST (vsakih 6h ali prvič) ----------
        if [ "$iter" -eq 1 ] || [ $((10#$current_hour % 6)) -eq 0 ]; then
            if check_update_list; then
                run_updates
            fi
        fi

        # ---------- 2) CCminer screen obstaja? ----------
        if ! screen -list 2>/dev/null | grep -q "CCminer"; then
            echo -e "\e[0;91mNo CCminer screen -> full start via start.sh\e[0m"
            nohup bash -c "sleep 2; exec ~/start.sh" </dev/null >/dev/null 2>&1 &
            exit 0
        fi

        # ---------- 3) config.json sanity ----------
        if [ ! -f ~/config.json ] || [ ! -s ~/config.json ]; then
            echo -e "\e[0;91mconfig.json missing -> full start via start.sh\e[0m"
            nohup bash -c "sleep 2; exec ~/start.sh" </dev/null >/dev/null 2>&1 &
            exit 0
        fi

        # ---------- 4) HASH check ----------
        hardcopy="$HOME/screen_hardcopy"
        merged_hardcopy="$HOME/merged_screen_hardcopy"
        rm -f "$hardcopy" "$merged_hardcopy"
        screen -S CCminer -X hardcopy -h "$hardcopy" 2>/dev/null

        if [ -f "$hardcopy" ]; then
            merge_log_entries "$hardcopy" "$merged_hardcopy"
            last_line=$(get_last_share "$merged_hardcopy")
            if [[ -z "$last_line" ]]; then
                echo -e "\e[93mno hash found -> restart\e[0m"
                restart_ccminer_screen
                ((iter++))
                continue
            fi
            hash_rate=$(echo "$last_line" | grep -oE '[0-9]+[0-9]*\.[0-9]+[[:space:]]*[k]?H/s' | head -n 1 | tr -d ' ')
            if [[ $hash_rate == *"kH/s"* ]]; then
                MHS=$(echo "$hash_rate" | awk '{print $1/1000}')
            elif [[ -n "$hash_rate" ]]; then
                MHS=$(echo "$hash_rate" | awk '{print $1/1000000}')
            fi
            FTIME=$(echo "$last_line" | grep -oE '\[[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\]' | head -n 1 | tr -d '[]')
            if [[ -n "$FTIME" ]]; then
                FTIME_TIMESTAMP=$(date -d "$FTIME" +"%s" 2>/dev/null)
                if [[ -n "$FTIME_TIMESTAMP" ]]; then
                    CURRENT_TIMESTAMP=$(date +"%s")
                    DIFF=$((CURRENT_TIMESTAMP - FTIME_TIMESTAMP))
                    DIFF_H=$((DIFF / 3600))
                    DIFF_M=$(( (DIFF % 3600) / 60 ))
                    DIFF_S=$((DIFF % 60))
                    echo -e "\e[93mcurrent MHS:\e[92m ${MHS} \e[93mfound b4: \e[92m${DIFF_H}\e[93m h \e[92m${DIFF_M}\e[93m m\e[92m ${DIFF_S}\e[93m s\e[0m"
                    MAX_DIFF=$(( MAX_DIFF_M * 60 ))
                    if [ "$MAX_DIFF" -lt "$DIFF" ]; then
                        echo -e "\e[93mhash time limit exceeded: \e[91m$((DIFF / 60))\e[93m > \e[92m$MAX_DIFF_M\e[0m"
                        restart_ccminer_screen
                        ((iter++))
                        continue
                    fi
                fi
            fi
        fi

        # ---------- 5) POOL check (name + host:port) ----------
        if load_pool_json; then
            CURRENT_POOLS=$(jq -r '.pools[] | "\(.name) \(.url | sub("stratum\\+tcp://"; ""))"' ~/config.json 2>/dev/null)
            if [ "$CURRENT_POOLS" != "$NEW_POOLS" ]; then
                echo -e "\e[0;93mPOOL CHANGE detected\e[0m"
                echo -e "\e[0;93m  current:\e[0m"
                echo "$CURRENT_POOLS" | sed 's/^/    /'
                echo -e "\e[0;93m  new:\e[0m"
                echo "$NEW_POOLS" | sed 's/^/    /'
                if build_config; then
                    echo "$NEW_POOLS" > ~/all.pools
                    rm -f ~/*.pool
                    echo "$NEW_NAME1" > ~/"$NEW_NAME1.pool"
                    echo -e "\e[0;92mRestarting on new pool: $NEW_NAME1\e[0m"
                    restart_ccminer_screen
                else
                    echo -e "\e[0;91mconfig build failed - keeping current setup\e[0m"
                fi
            else
                # echo -e "\e[93mpool unchanged: \e[92m$NEW_NAME1\e[0m"
            fi
        else
            echo -e "\e[0;91mFailed to load pool.json - skip pool check\e[0m"
        fi

    fi
    ((iter++))
done
