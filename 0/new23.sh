#!/bin/bash
# v.2026-12-05.001
#    F="new23.sh";cd ~/;rm -f $F;wget https://raw.githubusercontent.com/BLBMS/am-t/moje/0/$F;chmod +x $F

echo -e "\n\e[92mNEW Verus 2.3\e[0m\n"

cd ~/
mv ccminer ccminer22

rm -f start.sh
wget https://raw.githubusercontent.com/BLBMS/am-t/moje/0/start.sh
chmod +x start.sh

curl -fsSL https://raw.githubusercontent.com/zzpajk/ccminer-ARM-percore/main/tools/termux-install.sh -o ~/termux-install.sh
chmod +x ~/termux-install.sh
bash ~/termux-install.sh

cp ~/ccminer/ccminer-verus ccminer23

