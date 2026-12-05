#!/bin/bash
# v.2026-12-05.001
#    F="new-pop.sh";cd ~/;rm -f $F;wget https://raw.githubusercontent.com/BLBMS/am-t/moje/0/$F;chmod +x $F;~/$F

echo -e "\n\e[93mUpdate Termux\e[0m\n"
screen -ls | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit

rm -f start.sh
wget https://raw.githubusercontent.com/BLBMS/am-t/moje/0/start.sh
chmod +x start.sh
rm -f update.sh
wget https://raw.githubusercontent.com/BLBMS/am-t/moje/0/update.sh
chmod +x update.sh
echo -e "\n\e[92mZamenjan start.sh in update.sh\e[0m\n"

echo -e "\n\e[92mUpdate in Start\e[0m\n"
bash ~/update.sh
bash ~/start.sh
