#!/bin/bash
# v.2026-12-31.009
# by blbMS

# Barve
GRN='\e[0;92m'
YEL='\e[0;93m'
BLU='\e[1;94m'
RED='\e[1;91m'
RST='\e[0m'

echo -e "${YEL}===============================================${RST}"
ifconfig_out=$(ifconfig)
ip_line=$(echo "$ifconfig_out" | grep 'inet 192' | awk '{print $2}')
zzz=$(echo "$ip_line" | cut -d'.' -f3)
yyy=$(echo "$ip_line" | cut -d'.' -f4)
last_digit_zzz=$(echo "$zzz" | rev | cut -c1)
phone_ip="${last_digit_zzz}.${yyy}"
echo -e "\nIP     = ${YEL}${ip_line}${RST}"
echo -e "IP ID  = ${YEL}${phone_ip}${RST}"

for datoteka in ~/*.ww; do
    if [ -e "$datoteka" ]; then
        ime_iz_datoteke=$(basename "$datoteka")
        delavec=${ime_iz_datoteke%.ww}
        echo -e "Worker = ${YEL}${delavec}${RST}"
    fi
done

# Detect LineageOS
# Zaznaj OS
MANUF=$(getprop ro.product.manufacturer | tr '[:upper:]' '[:lower:]')
ROM=""
CLR="$GRN"

# Poskusi zaznati LineageOS
lineage_version=$(getprop ro.lineage.version)

if [[ -z "$lineage_version" ]]; then
  build_id=$(getprop ro.build.display.id)
  incremental=$(getprop ro.build.version.incremental)

  if [[ "$build_id" == *lineage* ]]; then
    lineage_version="$build_id"
  elif [[ "$incremental" == *lineage* ]]; then
    lineage_version="$incremental"
  fi
fi

lineage_major=$(echo "$lineage_version" | grep -oE '^([0-9]+(\.[0-9]+)?)')

if [[ -n "$lineage_major" ]]; then
  ROM="LineageOS $lineage_major"
  CLR="$BLU"
elif [[ "$MANUF" == samsung || "$MANUF" == huawei || "$MANUF" == lg || "$MANUF" == xiaomi ]]; then
  ROM="Stock ROM ($MANUF)"
  CLR="$GRN"
else
  ROM="Unknown"
  CLR="$RED"
fi

# Podatki
BUILD_REL=$(getprop ro.build.version.release)
BUILD_INC=$(getprop ro.build.version.incremental)
BIT_INC="${BUILD_INC: -5:1}"
CSC=$(getprop ro.csc.sales_code)
COUNTRY=$(getprop ro.csc.country_code)
OPERATOR=$(getprop ro.csc.operator)
LOCALE=$(getprop ro.product.locale)
MODEL=$(getprop ro.product.model)
DEVICE=$(getprop ro.product.device)
FINGERPRINT=$(getprop ro.build.fingerprint | cut -d'/' -f1)

BOOT_L=$(getprop ro.bootloader)
BOOTFLASH=$(getprop ro.boot.flash.locked)
BOOT_V=$(getprop ro.boot.verifiedbootstate)

case "$BOOTFLASH" in
    0) BOOT_F="unlocked" ;;
    1) BOOT_F="locked" ;;
    *) BOOT_F="unknown ($BOOTFLASH)" ;;
esac

if su -c id 2>&1 | grep -q "No su program found"; then
    ROOT="no root"
else
    ROOT="root"
fi

mem_total=$(free -h | grep Mem | awk '{print $2}')
mem_used=$(free -h | grep Mem | awk '{print $3}')
mem_free=$(free -h | grep Mem | awk '{print $4}')
mem_available=$(free -h | grep Mem | awk '{print $7}')

disk_total=$(df -h /data | awk 'NR==2 {print $2}')
disk_used=$(df -h /data | awk 'NR==2 {print $3}')
disk_free=$(df -h /data | awk 'NR==2 {print $4}')
disk_usage=$(df -h /data | awk 'NR==2 {print $5}')

# Izpis
echo -e "${CLR}===============================================${RST}"
echo -e "ROM type          : ${CLR}${ROM}${RST}"
echo -e "Android/Build/Bit : ${CLR}${BUILD_REL} / ${BUILD_INC} / ${BIT_INC}${RST}"
echo -e "CSC/Country       : ${CLR}${CSC:-"-"} / ${COUNTRY}${RST}"
echo -e "Local/Operator    : ${CLR}${LOCALE} / ${OPERATOR}${RST}"
echo -e "Codename/Device   : ${CLR}${DEVICE} / ${MODEL}${RST}"
echo -e "Build Finger      : ${CLR}${FINGERPRINT}${RST}"
echo -e "${CLR}===============================================${RST}"
echo -e "BootLoader/Verify : ${CLR}${BOOT_L} / ${BOOT_V}${RST}"
echo -e "Boot Flash/ROOT   : ${CLR}${BOOT_F} / ${ROOT}${RST}"
echo -e "${CLR}===============================================${RST}"
echo -e "DISK Total/Free   : ${CLR}${disk_total} / ${disk_free}${RST}"
echo -e "DISK Used/Usage   : ${CLR}${disk_used} / ${disk_usage}${RST}"
echo -e "${CLR}===============================================${RST}"
echo -e "MEM Total/Free    : ${CLR}${mem_total} / ${mem_free}${RST}"
echo -e "MEM Used/Avalbl   : ${CLR}${mem_used} / ${mem_available}${RST}"
echo -e "${CLR}===============================================${RST}"

#for i in {0..7}; do
#  echo "CPU$i: $(cat /sys/devices/system/cpu/cpu$i/cpufreq/scaling_cur_freq 2>/dev/null || echo "Ni podatka")"
#done

MTUNE=" a64fx ampere1 ampere1a apple-a10 apple-a11 apple-a12 apple-a13 apple-a14 apple-a15 apple-a16 apple-a7 apple-a8 apple-a9 apple-latest apple-m1 apple-m2 \
apple-s4 apple-s5 carmel cortex-a34 cortex-a35 cortex-a510 cortex-a53 cortex-a55 cortex-a57 cortex-a65 cortex-a65ae cortex-a710 cortex-a715 cortex-a72 cortex-a73 \
cortex-a75 cortex-a76 cortex-a76ae cortex-a77 cortex-a78 cortex-a78c cortex-r82 cortex-x1 cortex-x1c cortex-x2 cortex-x3 cyclone exynos-m3 exynos-m4 exynos-m5 \
falkor generic kryo neoverse-512tvb neoverse-e1 neoverse-n1 neoverse-n2 neoverse-v1 neoverse-v2 saphira thunderx thunderx2t99 thunderx3t110 thunderxt81 \
thunderxt83 thunderxt88 tsv110 "

output=$(lscpu | grep "Model name:" | awk -F ': ' '{print $2}' | tr -d ' ' | tr '[:upper:]' '[:lower:]')
IFS=$'\n' read -rd '' -a cpus <<< "$output"
num_cpus="${#cpus[@]}"

CORE=""
CPU_INDEX=0

for ((i = 0; i < num_cpus; i++)); do
    COREy="${cpus[i]}"
    eval "CPU$((i))=\"${cpus[i]}\""

    if [[ " $MTUNE " =~ " $COREy " ]]; then
        echo -e "\e[0;92mCORE $i: \"$COREy\"\e[0m"

        COREx="-mtune=${cpus[i]} "
        CORE="$CORE$COREx"

        # Izpiši frekvence vseh jeder tega tipa
        for ((j = 0; j < 8; j++)); do
            CPU_PATH="/sys/devices/system/cpu/cpu$j/cpufreq"
            [ -d "$CPU_PATH" ] || continue

            CPU_TYPE=$(cat "$CPU_PATH/cpuinfo_max_freq" 2>/dev/null)

            # Razvrščanje po skupinah jeder
            if [[ "$COREy" == "cortex-a55" && "$j" -le 3 ]] ||
               [[ "$COREy" == "exynos-m3" && "$j" -ge 4 ]]; then
                echo "CPU$j: $(cat "$CPU_PATH/scaling_cur_freq" 2>/dev/null || echo "Ni podatka")"
            fi
        done
    fi
done

exit
output=$(lscpu | grep "Model name:" | awk -F ': ' '{print $2}' | tr -d ' ' | tr '[:upper:]' '[:lower:]')
IFS=$'\n' read -rd '' -a cpus <<< "$output"
num_cpus="${#cpus[@]}"
CORE=""
# Izpiši vrednosti za vsak CPU
for ((i = 0; i < num_cpus; i++)); do
    COREy="${cpus[i]}"
    eval "CPU$((i))=\"${cpus[i]}\""
    if [[ " $MTUNE " =~ " $COREy " ]]; then
        # echo -e "\e[0;92mCORE: CPU$i: \"$COREy\" IS in the MTUNE database\e[0m"
        echo -e "\e[0;92mCORE: CPU$i: \"$COREy\"\e[0m"
        COREx="-mtune=${cpus[i]} "
        CORE="$CORE$COREx"        
    else
        # echo -e "\e[0;91mCORE: CPU$i: \"$COREy\" NOT in the MTUNE database\e[0m"
        echo -e "\e[0;91mCORE: CPU$i: \"$COREy\"\e[0m"
    fi
done

#ARMV80=" cortex-a34 cortex-a35 cortex-a53 cortex-a57 cortex-a72 cortex-a73 exynos-m1 exynos-m2 "
#ARMV81=" thunder-x2 "
#ARMV82=" cortex-a55 cortex-a75 cortex-a76 cortex-a77 cortex-a78 cortex-x1 neoverse-n1 cortex-a65 cortex-a65ae cortex-a76ae cortex-a67c cortex-x1c exynos-m3 exynos-m4 exynos-m5 "
#ARMV83=" thunder-x3 "
#ARMV84=" neoverse-v1 neoverse-n2 "
#ARMV85=" apple-m2 "
#ARMV89=" cortex-a510 cortex-a710 cortex-a715 cortex-x2 cortex-x3 cortex-x4 cortex-v2 "
#check_match() {
#    local cpu_var="CPU$1"
#    local cpu_value="${!cpu_var}"
#    for j in {0..5} 9; do
#        local armv_var_p="armv8.$j"
#        local armv_var="ARMV8$j"
#        for value in ${!armv_var}; do
#            if [ "$cpu_value" = "$value" ]; then
#                #echo -e "\e[0;92m$cpu_var: $cpu_value is part of ARM family: $armv_var_p\e[0m"
#                echo -e "\e[0;92m$cpu_var: $cpu_value\e[0m"
#            ARCH=$armv_var_p   
#            fi
#        done
#    done
#}

#for i in $(seq 0 $((num_cpus - 1))); do
#    check_match $i
#done
#if [[ "$ARCH" = "armv8.0" ]]; then
#    ARCH="armv8"
#fi
#echo -e "\n\e[0;97mARCH=-march=$ARCH-a+crypto"
#echo -e "CORE=$CORE\e[0m\n"
    
