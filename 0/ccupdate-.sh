#!/bin/bash
# v.2026-12-08.001

GITHUB="https://raw.githubusercontent.com/BLBMS/am-t/moje/0"
MAX_DIFF_M=5
timeout1="1000"; timeout2="500"; timelimit="1000"

ip=$(ifconfig 2>/dev/null | grep -oP 'inet \K[\d.]+(?=\s)' | grep -v '127.0.0.1')
ime_iz_ww=$(basename ~/*.ww); DELAVEC=${ime_iz_ww%.ww}

# --- prenesi pool.json, izlušči order 1..N, pripravi NEW_POOLS in NEW_ORDERS ---
load_pool_json() {
    rm -f pool.json; wget -q "$GITHUB/pool.json"; [ -f pool.json ] || return 1
    MAX_ORDER=$(jq -r '.[]|select(.order!="0" and .order!=null)|.order' pool.json | sort -n | tail -1)
    [ -z "$MAX_ORDER" ] && return 1
    NEW_POOLS=""; NEW_ORDERS=""; NEW_NAME1=""; USER1=""; PASS1=""
    for ((i=1; i<=MAX_ORDER; i++)); do
        NAME=$(jq -r --arg i "$i" '.[]|select(.order==$i)|.name' pool.json | head -1)
        POOL=$(jq -r --arg i "$i" '.[]|select(.order==$i)|.pool' pool.json | head -1)
        USER=$(jq -r --arg i "$i" '.[]|select(.order==$i)|.user' pool.json | head -1)
        PASS=$(jq -r --arg i "$i" '.[]|select(.order==$i)|.pass' pool.json | head -1)
        [ -z "$NAME" ] && continue
        HOST=${POOL%:*}
        NEW_POOLS+="${HOST}"$'\n'
        if [ "$i" -eq 1 ]; then
            NEW_NAME1="$NAME"; USER1="$USER"; PASS1="$PASS"
            NEW_ORDERS+=$(printf '{"name":"%s","url":"stratum+tcp://%s","timeout":%s,"disabled":0}' "$NAME" "$POOL" "$timeout1")
        else
            NEW_ORDERS+=$(printf '{"name":"%s","url":"stratum+tcp://%s","timeout":%s,"time-limit":%s,"disabled":0}' "$NAME" "$POOL" "$timeout2" "$timelimit")
        fi
        [ "$i" -lt "$MAX_ORDER" ] && NEW_ORDERS+=","
    done
    # odstrani trailing newline iz NEW_POOLS
    NEW_POOLS="${NEW_POOLS%$'\n'}"
    return 0
}

# --- zgradi config.json iz predloge ---
build_config() {
    rm -f config_orders.json; wget -q "$GITHUB/config_orders.json"
    [ -f config_orders.json ] || return 1
    sed -i "s#ORDERS#$NEW_ORDERS#g; s#USER#$USER1#g; s#DELAVEC#$DELAVEC#g; s#PASS#$PASS1#g" config_orders.json
    rm -f config.json; jq . config_orders.json > config.json
    [ -f config.json ]
}

restart_miner() {
    screen -S CCminer -X quit 2>/dev/null; sleep 1
    pkill -9 ccminer 2>/dev/null; sleep 1
    screen -dmS CCminer bash -c "~/ccminer23 -c ~/config.json"
}

# --- preveri update.list: preimenuj starega, prenesi novega, diff ---
check_update_list() {
    [ -f update.list ] && mv update.list update.old
    rm -f update.list; wget -q "$GITHUB/update.list"
    [ -f update.list ] || return 1
    [ -f update.old ] || { rm -f update.old; return 0; }   # prvič -> naredi update
    if diff -q update.list update.old >/dev/null 2>&1; then
        rm -f update.old; return 1                          # enako -> ni update
    fi
    rm -f update.old; return 0                              # različno -> update
}

# --- glavna zanka ---
iter=1
echo -e "\e[96m== $(date '+%Y.%m.%d %H:%M:%S') == ($iter) ==\e[0m"
while true; do
    sleep $((60 - $(date +%s) % 60))
    MIN=$(date +%M); SEC=$(date +%S); HOUR=$(date +%H)
    [ "$MIN" != "00" ] || [ "$SEC" -gt 3 ] && { ((iter++)); continue; }
    echo -e "\e[96m== $(date '+%Y.%m.%d %H:%M:%S') == ($iter) ==\e[0m"

    # ===== 1) UPDATE CHECK (vsakih 6 ur) =====
    if [ "$((10#$HOUR % 6))" -eq 0 ]; then
        if check_update_list; then
            echo -e "\e[0;94mUpdate.list changed -> running update.sh\e[0m"
            bash ~/update.sh
            # če se je ccupdate.sh spremenil, se re-exec-aj
            if [ "$(md5sum ~/ccupdate.sh | awk '{print $1}')" != "$SELF_MD5" ]; then
                echo -e "\e[0;92mccupdate.sh changed -> exec self\e[0m"
                exec ~/ccupdate.sh
            fi
            # če se je start.sh spremenil, zaženi start.sh in izstopi
            if [ "$(md5sum ~/start.sh | awk '{print $1}')" != "$START_MD5" ]; then
                echo -e "\e[0;92mstart.sh changed -> restart via start.sh\e[0m"
                nohup bash -c "sleep 2; ~/start.sh" >/dev/null 2>&1 &
                exit 0
            fi
        fi
    fi

    # ===== 2) HEALTH: ccminer teče? =====
    if ! screen -list | grep -q "CCminer"; then
        load_pool_json && build_config && { echo "$NEW_POOLS" > ~/all.pools; }
        restart_miner; ((iter++)); continue
    fi

    # ===== 3) HASH CHECK (vsako minuto) =====
    rm -f hardcopy merged_hardcopy
    screen -S CCminer -X hardcopy -h hardcopy
    if [ -f hardcopy ]; then
        awk 'BEGIN{b=""} /^\[[0-9]{4}-/ {if(b!="")print b; b=$0; next} {b=b" "$0} END{if(b!="")print b}' hardcopy > merged_hardcopy
        last_line=$(grep -E "accepted.*(yes|boooo)" merged_hardcopy | tail -1)
        if [ -z "$last_line" ]; then
            echo -e "\e[93mno hash found -> restart\e[0m"
            restart_miner; ((iter++)); continue
        fi
        FTIME=$(echo "$last_line" | grep -oE '\[[0-9-]+ [0-9:]+\]' | head -1 | tr -d '[]')
        DIFF=$(( $(date +%s) - $(date -d "$FTIME" +%s 2>/dev/null) ))
        echo -e "\e[93mfound b4: \e[92m$((DIFF/3600))\e[93m h \e[92m$(((DIFF%3600)/60))\e[93m m\e[92m $((DIFF%60))\e[93m s\e[0m"
        if [ $((MAX_DIFF_M*60)) -lt "$DIFF" ]; then
            echo -e "\e[93mhash timeout -> restart\e[0m"
            restart_miner; ((iter++)); continue
        fi
    fi

    # ===== 4) POOL CHECK (vsako uro) =====
    if load_pool_json; then
        CURRENT=$(cat ~/all.pools 2>/dev/null)
        if [ "$CURRENT" != "$NEW_POOLS" ]; then
            echo -e "\e[0;93mPOOL CHANGE:\e[0m"
            diff <(echo "$CURRENT") <(echo "$NEW_POOLS") | sed 's/^/    /'
            if build_config; then
                echo "$NEW_POOLS" > ~/all.pools
                echo -e "\e[0;92mRestarting on new pool: $NEW_NAME1\e[0m"
                restart_miner
            fi
        else
            echo -e "\e[93mpool unchanged: $NEW_NAME1\e[0m"
        fi
    fi

    ((iter++))
done
