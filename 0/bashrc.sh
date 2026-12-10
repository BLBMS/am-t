cd ~/

# briše Welcome to Termux!
if [ -f /data/data/com.termux/files/usr/etc/motd ]; then
    mv /data/data/com.termux/files/usr/etc/motd /data/data/com.termux/files/usr/etc/motd.txt
fi

rm -f "$HOME/.nanorc"
echo "set tabsize 4" > "$HOME/.nanorc"

PS1_old="$PS1"
                
# na novo nastavim .bashrc

# briše cel ~/.bashrc  ---------------------------------------------------------
MYGIT="https://raw.githubusercontent.com/BLBMS/am-t/moje/0"
F="bashrc.tmp"
rm -f "$HOME/.bashrc"
wget -O "$HOME/.bashrc" -q "$MYGIT/$F"



