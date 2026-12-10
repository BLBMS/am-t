#!/bin/bash
# v2026-12-10
#   POP="12";cd ~/;rm -f pop$POP.sh;wget -q https://raw.githubusercontent.com/BLBMS/am-t/moje/0/pop$POP.sh;chmod +x pop$POP.sh;./pop$POP.sh

# briše Welcome to Termux!
if [ -f /data/data/com.termux/files/usr/etc/motd ]; then
    mv /data/data/com.termux/files/usr/etc/motd /data/data/com.termux/files/usr/etc/motd.txt
fi

echo "set tabsize 4" > "$HOME/.nanorc"

for datoteka in ~/*.ww; do
  if [ -e "$datoteka" ]; then
    ime_iz_datoteke=$(basename "$datoteka")
    delavec=${ime_iz_datoteke%.ww}
    echo -e "\n\e[92m  Worker from .ww file: $delavec\e[0m"
  fi
done

# Nastavi IP - za 192.168.yyy.zzz
ifconfig_out=$(ifconfig)
ip_line=$(echo "$ifconfig_out" | grep 'inet 192' | awk '{print $2}')
zzz=$(echo "$ip_line" | cut -d'.' -f3)
yyy=$(echo "$ip_line" | cut -d'.' -f4)
last_digit_zzz=$(echo "$zzz" | rev | cut -c1)
phone_ip="${last_digit_zzz}.${yyy}"
echo -e "\nIP   = \e[92m$ip_line\e[0m"
echo -e "\nIP ID= \e[92m$phone_ip\e[0m"

PS1_old="$PS1"
# na novo nastavim .bashrc

cd ~/
# briše cel ~/.bashrc  ---------------------------------------------------------
MYGIT="https://raw.githubusercontent.com/BLBMS/am-t/moje/0"
F="bashrc.tmp"
wget -O "$HOME/$F" -q "$MYGIT/$F" # && chmod +x "$HOME/$F"
mv $F .bashrc
sed -i "s|DELAVEC|$delavec|g" ~/.bashrc
sed -i "s|IPIPIP|$phone_ip|g" ~/.bashrc
# konec .bashrc  ---------------------------------------------------------

echo "all done"
