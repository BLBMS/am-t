#!/bin/bash
# v.2026-12-10

# posodobi datoteko update.list
github="https://raw.githubusercontent.com/BLBMS/am-t/moje/0"
rm -f update.list
wget -q "$github/update.list"
UPDATE_LIST="update.list"
need_restart=0

# Preberi update.list in preveri vsako datoteko
while IFS=' ' read -r file new_date; do
    if [ -f "$file" ]; then # če obstaja
        # Preveri, če je datum v drugi vrstici
        current_date=$(sed -n '2p' "$file" | grep -oP '(?<=# v\.)\d{4}-\d{2}-\d{2}')

        if [ -z "$current_date" ]; then
            # Če ni datuma v drugi vrstici, posodobi datoteko
            echo -e "\e[0;92m$file \e[0;95mUpdating - no date found in file.\e[0m"
            rm -f "$file"
            wget -q "$github/$file"
            if [[ "$file" == "start.sh" || "$file" == "ccupdate.sh" ]]; then
                need_restart_miner=1
            fi
            if [[ "$file" == "bashrc.sh" ]]; then
                need_restart_bashrc=1
            fi
        else
            # Primerjaj datumae
            if [[ "$new_date" > "$current_date" ]]; then
                echo -e "\e[0;92m$file \e[0;94mUpdating to new version.\e[0m"
                rm -f "$file"
                wget -q "$github/$file"
                if [[ "$file" == "start.sh" || "$file" == "ccupdate.sh" ]]; then
                    need_restart_miner=1
                fi
                if [[ "$file" == "bashrc.sh" ]]; then
                    need_restart_bashrc=1
                fi
            elif [[ "$new_date" < "$current_date" ]]; then
                echo -e "\e[0;93m$file \e[0;91mDOWNGRADING to OLD version.\e[0m"
                rm -f "$file"
                wget -q "$github/$file"
                if [[ "$file" == "start.sh" || "$file" == "ccupdate.sh" ]]; then
                    need_restart_miner=1
                fi
                if [[ "$file" == "bashrc.sh" ]]; then
                    need_restart_bashrc=1
                fi
            else
                echo -e "\e[0;93m$file \e[0;90mis up to date.\e[0m"
            fi
        fi
    else
        echo -e "\e[0;92m$file \e[0;93mDownloading - not exist.\e[0m"
        wget -q "$github/$file"

        if [[ "$file" == "start.sh" || "$file" == "ccupdate.sh" ]]; then
                need_restart_miner=1
        fi
        if [[ "$file" == "bashrc.sh" ]]; then
                need_restart_bashrc=1
        fi
    fi
    if [[ "$file" == *.sh ]]; then
        chmod +x "$file"
    fi
done < "$UPDATE_LIST"

echo -e "\e[0;96m\nneed_restart=$need_restart\e[0m"

if [[ "$need_restart_miner" == 1 ]]; then
    echo -e "\e[0;92m\nRESTART MINER\e[0m"
    screen -ls | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit
    if (screen -list | grep -q -i "ccminer\|Update"); then
        killall ccminer
        killall ccupdate
        killall screen
    fi
    bash ~/start.sh
fi

if [[ "$need_restart_bashrc" == 1 ]]; then
    echo -e "\e[0;92m\nNEW .bashrc\e[0m"
    bash ~/bashrc.sh
#    bash ~/.bashrc    # NE DELA ZA VSE LUPINE
fi
