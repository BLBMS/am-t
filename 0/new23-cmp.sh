#!/bin/bash
# v.2026-12-28.001
#    F="new23-cmp.sh";cd ~/;rm -f $F;wget https://raw.githubusercontent.com/BLBMS/am-t/moje/0/$F;chmod +x $F;~/$F

echo -e "\n\e[93mUpdate Termux\e[0m\n"
screen -ls | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit
yes | pkg update ; yes | pkg upgrade ; pkg install -y wget net-tools nano screen jq bc

echo -e "\n\e[93mNEW Verus 2.3\e[0m\n"
cd ~/
mv ccminer ccminer22

rm -f start.sh
wget https://raw.githubusercontent.com/BLBMS/am-t/moje/0/start.sh
chmod +x start.sh
rm -f update.sh
wget https://raw.githubusercontent.com/BLBMS/am-t/moje/0/update.sh
chmod +x update.sh
echo -e "\n\e[92mZamenjan start.sh in update.sh\e[0m\n"
cat *.ww

MODEL=$(getprop ro.product.model)
echo -e "Device : ${MODEL}"
cat *.ww
cd

echo -e "\n\e[93mCopy new 2.3 miner\e[0m\n"
rm -f ccminer 23

case $MODEL in
    "SM-G970F")
        echo " $MODEL Samsung Galaxy S10"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.S10
        ;;
    "SM-G960F")
        echo " $MODEL Samsung Galaxy S9"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.S9
        ;;
    "SM-G950F")
        echo " $MODEL Samsung Galaxy S8"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.S8
        ;;
    "SM-A520F")
        echo " $MODEL Samsung Galaxy A5"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.A5
        ;;
    "SM-A530F")
        echo " $MODEL Samsung Galaxy A8"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.A8
        ;;
    "SM-A415F")
        echo " $MODEL Samsung Galaxy A41"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.A41
        ;;
    "SM-J730F")
        echo " $MODEL Samsung Galaxy J7"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.J7
        ;;
    "VNS-L21")
        echo " $MODEL Huawei P9"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.P9
        ;;
    "VTR-L09")
        echo " $MODEL Huawei P10"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.P10
        ;;
    "EML-L29")
        echo " $MODEL Huawei P20"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.P20
        ;;
    "ANE-LX1")
        echo " $MODEL Huawei P20 lite"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.P20l
        ;;
    "PRA-LX1")
        echo " $MODEL Huawei P8 lite"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.HP8l
        ;;
    "LLD-L31")
        echo " $MODEL Honor 9 lite"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.HO9l
        ;;
    "STF-L09")
        echo " $MODEL Honor 9"
        wget -O ccminer23 https://raw.githubusercontent.com/BLBMS/am-t/moje/0/ccminer23.HO9
        ;;
# ADD NEW MODEL
    *)
        echo "----------------------------------------------------------"
        echo -e "\e[0;91m  Unknown model: $MODEL -> compile\e[0m"
        echo -e "\n\e[93mPrenašam miner\e[0m\n"
        curl -fsSL https://raw.githubusercontent.com/zzpajk/ccminer-ARM-percore/main/tools/termux-install.sh -o ~/termux-install.sh
        chmod +x ~/termux-install.sh
        
        echo -e "\n\e[93mInstalling miner\e[0m\n"
        cat *.ww
        bash ~/termux-install.sh
        cp ~/ccminer/ccminer-verus ccminer23
        echo -e "\n\e[92m--Done compile--\e[0m\n"        
        echo "----------------------------------------------------------"
        # exit 0
        ;;
esac

chmod +x ccminer23
echo -e "\n\e[92m--Inštalirano--\e[0m\n"

echo -e "\n\e[92mUpdate in Start\e[0m\n"
bash ~/update.sh
bash ~/start.sh
