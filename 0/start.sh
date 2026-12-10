#!/bin/bash
# v.2026-12-09
# start 18
# verus 2.3
# threads & priority

LOG="$HOME/start.log"
# rotiraj log, če je večji od 100 KB
if [ -f "$LOG" ] && [ "$(stat -c%s "$LOG" 2>/dev/null || echo 0)" -gt 102400 ]; then
    mv -f "$LOG" "$LOG.1"
fi
# vsa nadaljnja izpisa gresta hkrati na terminal in v log
exec > >(tee -a "$LOG") 2>&1
echo "===== start.sh begin: $(date '+%Y-%m-%d %H:%M:%S') ====="

if ! command -v screen &> /dev/null; then
    pkg install screen -y
fi

cd ~/
sshd
GITHUB="https://raw.githubusercontent.com/BLBMS/am-t/moje/0"
timeout1="1000"
timeout2="500"
timelimit="1000"

# -----------------------------------------------------------------------------------------
screen_start_pool() {
    screen -ls | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit
    if (screen -list | grep -q -i "CCminer"); then
        killall ccminer
        screen -ls | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit
        screen -wipe 1>/dev/null 2>&1
        if (screen -list | grep -q -i "CCminer"); then
            killall screen
            screen -ls | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit
            screen -wipe 1>/dev/null 2>&1
            if (screen -list | grep -q -i "CCminer"); then
                rm -rf $HOME/.screen/*
                screen -ls | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit
                screen -wipe 1>/dev/null 2>&1
            fi
        fi
    fi
    sleep 1
    screen -dmS CCminer 1>/dev/null 2>&1
    screen -S CCminer -X stuff "~/ccminer23 -c ./config.json\n" 1>/dev/null 2>&1
    screen -dmS Update 1>/dev/null 2>&1
    screen -S Update -X stuff "~/ccupdate.sh\n" 1>/dev/null 2>&1
    rm -f ~/*.pool
    echo "$NAME1" > ~/"$NAME1.pool"
    sleep 1
    screen -ls | sed -E "s/CCminer/\x1b[32m&\x1b[0m/g; s/Update/\x1b[36m&\x1b[0m/g" | tail -n +2 | head -n -1
}

screen_current_hash() {
    rm -f hardcopy.*
    screen -S CCminer -X hardcopy
    last_line=$(tac hardcopy.0 | grep -m 1 "yes!" | head -n 1)
    if [[ -n "$last_line" ]]; then
        MHS=$(echo "$last_line" | awk '{print $(NF-2)}' | awk '{print $1/1000}')
        FTIME=$(echo "$last_line" | awk '{print $1" "$2}')
        FTIME=$(echo "$FTIME" | tr -d '[]')
        FTIME_TIMESTAMP=$(date -d "$FTIME" +"%s" 2>/dev/null)
        CURRENT_TIMESTAMP=$(date +"%s")
        DIFF=$((CURRENT_TIMESTAMP - FTIME_TIMESTAMP))
        DIFF_H=$((DIFF / 3600))
        DIFF_M=$(( (DIFF % 3600) / 60 ))
        DIFF_S=$((DIFF % 60))
        echo -e "\e[93mcMHS:\e[92m $MHS \e[93mfound before: \e[92m$DIFF_H\e[93m h \e[92m$DIFF_M\e[93m m\e[92m $DIFF_S\e[93m s\e[0m"
    fi
}

screen_dead() {
    if screen -ls | grep -i 'dead'; then
        printf "\n\e[91m There are dead screen sessions -> STOP! \e[0m"
        screen -ls | grep -o "[0-9]\+\.Dead" | awk '{print }' | xargs -I {} screen -X -S {} quit
        screen -wipe 1>/dev/null 2>&1
        if screen -ls | grep -i 'dead'; then
            killall screen
            if screen -ls | grep -i 'dead'; then
                rm -rf $HOME/.screen/*
            fi
        fi
    fi
}

# -----------------------------------------------------------------------------------------
# program
# -----------------------------------------------------------------------------------------
ip=$(ifconfig 2>/dev/null | grep -oP 'inet \K[\d.]+(?=\s)' | grep -v '127.0.0.1')
echo -e "\e[0m  Device ip  :\e[96m $ip\e[0m"

ime_iz_ww=$(basename ~/*.ww 2>/dev/null)
DELAVEC=${ime_iz_ww%.ww}
echo -e "\e[0m  Worker     :\e[96m $DELAVEC\e[0m"

# obstoječi pool marker (.pool)
if ls ~/*.pool >/dev/null 2>&1; then
    ime_iz_pool=$(basename ~/*.pool)
    obst_pool=${ime_iz_pool%.pool}
else
    obst_pool=""
fi

echo "[STAGE] obst_pool = '${obst_pool:-<none>}'"

echo -e "\e[0m  First pool :\e[96m ${obst_pool:-<none>}\e[0m"

# --- THREADS: ~/N.threads (npr. 6.threads -> 6), privzeto 8 ---
THREADS=8
for f in ~/*.threads; do
    [ -f "$f" ] || continue
    v=$(basename "$f" .threads)
    if [[ "$v" =~ ^[0-9]+$ ]]; then
        THREADS=$v
    fi
    break
done
echo -e "\e[0m  Threads    :\e[96m $THREADS\e[0m"

# --- PRIORITY: ~/N.priority (npr. 2.priority -> 2), privzeto 1 ---
PRIORITY=1
for f in ~/*.priority; do
    [ -f "$f" ] || continue
    v=$(basename "$f" .priority)
    if [[ "$v" =~ ^[0-9]+$ ]]; then
        PRIORITY=$v
    fi
    break
done
echo -e "\e[0m  Priority   :\e[96m $PRIORITY\e[0m"

# --- prenesi pool.json in config_orders.json ---
rm -f ~/pool.json
wget -q "$GITHUB/pool.json" -O ~/pool.json 2>/dev/null
if [ ! -s ~/pool.json ]; then
    echo -e "\e[0;91mERROR: cannot download pool.json\e[0m"
    exit 1
fi
rm -f ~/config_orders.json
wget -q "$GITHUB/config_orders.json" -O ~/config_orders.json 2>/dev/null
if [ ! -s ~/config_orders.json ]; then
    echo -e "\e[0;91mERROR: cannot download config_orders.json\e[0m"
    exit 1
fi

# --- izlušči poole po order (1..max) ---
max_order=$(jq -r '[.[]|select(.order!="0" and .order!=null)|(.order|tonumber? // 0)]|max' ~/pool.json 2>/dev/null)
if [ -z "$max_order" ] || [ "$max_order" = "null" ] || [ "$max_order" -lt 1 ]; then
    echo -e "\e[0;91mERROR: no valid order in pool.json\e[0m"
    exit 1
fi

ORDERS=""
ALL_POOLS=""
USER1=""
PASS1=""
NAME1=""
first_pool=1

for ((i=1; i<=max_order; i++)); do
    NAME=$(jq -r --argjson i "$i" '.[]|select((.order|tonumber? // -1)==$i)|.name' ~/pool.json 2>/dev/null | head -1)
    POOL=$(jq -r --argjson i "$i" '.[]|select((.order|tonumber? // -1)==$i)|.pool' ~/pool.json 2>/dev/null | head -1)
    USER=$(jq -r --argjson i "$i" '.[]|select((.order|tonumber? // -1)==$i)|.user' ~/pool.json 2>/dev/null | head -1)
    PASS=$(jq -r --argjson i "$i" '.[]|select((.order|tonumber? // -1)==$i)|.pass' ~/pool.json 2>/dev/null | head -1)
    [ -z "$NAME" ] && continue

    echo -e "\e[0;93m$i:\e[0;92m $NAME \e[0;93m/\e[0;94m $POOL\e[0m"
    ALL_POOLS+="${NAME} ${POOL}"$'\n'

    if [ "$first_pool" -eq 1 ]; then
        NAME1="$NAME"
        USER1="$USER"
        PASS1="$PASS"
        ORDERS+=$(printf '{"name":"%s","url":"stratum+tcp://%s","timeout":%s,"disabled":0}' "$NAME" "$POOL" "$timeout1")
        first_pool=0
    else
        ORDERS+=$(printf '{"name":"%s","url":"stratum+tcp://%s","timeout":%s,"time-limit":%s,"disabled":0}' "$NAME" "$POOL" "$timeout2" "$timelimit")
    fi
    ORDERS+=","
done

ORDERS="${ORDERS%,}"
ALL_POOLS="${ALL_POOLS%$'\n'}"

if [ -z "$NAME1" ]; then
    echo -e "\e[0;91mERROR: no valid pool in pool.json\e[0m"
    exit 1
fi

echo "$ALL_POOLS" > ~/all.pools

# --- zgradi config.json ---
# vrstni red: najprej številke, nato ORDERS (JSON), nato USER/DELAVEC/PASS
sed -i "s#THREADS#$THREADS#g; s#PRIORITY#$PRIORITY#g; s#ORDERS#$ORDERS#g; s#USER#$USER1#g; s#DELAVEC#$DELAVEC#g; s#PASS#$PASS1#g" ~/config_orders.json
rm -f ~/config.json
jq . ~/config_orders.json > ~/config.json 2>/dev/null
if [ ! -s ~/config.json ]; then
    echo -e "\e[0;91mERROR: config.json build failed\e[0m"
    exit 1
fi

screen_dead

# --- odločitev: isti pool ali nov ---
if [ "$NAME1" != "$obst_pool" ]; then
    echo -e "\e[0;92m Starting CCminer on NEW POOL: $NAME1\e[0m\n"
    echo "[STAGE] calling screen_start_pool (reason: new pool)"
    screen_start_pool
elif ! (screen -list | grep -q -i "CCminer"); then
    echo -e "\n\e[0;91m There are no CCminer\n\e[0m"
    echo "[STAGE] calling screen_start_pool (reason: no CCminer)"
    screen_start_pool
else
    echo -e "\e[93m  Same pool:\e[92m $NAME1 = $obst_pool\e[0m"
    screen_current_hash
    if [[ "$DIFF_H" -gt "0" || "$DIFF_M" -gt "14" ]]; then
        echo -e "\e[0;92m Restarting CCminer on POOL: $NAME1 time: $DIFF_H:$DIFF_M\e[0m\n"
        echo "[STAGE] calling screen_start_pool (reason: hash stale)"
        screen_start_pool
    fi
fi
