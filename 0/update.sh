#!/bin/bash
# v.2026-12-05
# posodobi datoteko update.list
github="https://raw.githubusercontent.com/BLBMS/am-t/moje/0"
rm -f update.list
#wget https://raw.githubusercontent.com/BLBMS/am-t/moje/0/update.list
wget -q "$github/update.list"
UPDATE_LIST="update.list"
need_restart=0

# Preberi update.list in preveri vsako datoteko
while IFS=' ' read -r file new_date; do
    #echo -e "\e[0;96m--file    : $file--\e[0m"
    #echo -e "\e[0;96m--new_date: $new_date--\e[0m"
    if [ -f "$file" ]; then # če obstaja
        # Preveri, če je datum v drugi vrstici
        current_date=$(sed -n '2p' "$file" | grep -oP '(?<=# v\.)\d{4}-\d{2}-\d{2}')

        if [ -z "$current_date" ]; then
            # Če ni datuma v drugi vrstici, posodobi datoteko
            echo -e "\e[0;94mUpdating \e[0;92m$file \e[0;94m- no date found in file.\e[0m"
            rm -f "$file"
            wget -q "$github/$file"
            if [[ "$file" == "start.sh" || "$file" == "ccupdate.sh" ]]; then
                need_restart=1
            fi
            if [[ "$file" == "bashrc.tmp" ]]; then
                need_restart=2
            fi
        else
            # Primerjaj datuma
            if [[ "$new_date" > "$current_date" ]]; then
                echo -e "\e[0;94mUpdating \e[0;92m$file \e[0;94m- to new version.\e[0m"
                rm -f "$file"
                wget -q "$github/$file"
                if [[ "$file" == "start.sh" || "$file" == "ccupdate.sh" ]]; then
                    need_restart=1
                fi
                if [[ "$file" == "bashrc.tmp" ]]; then
                    need_restart=2
                fi
            elif [[ "$new_date" < "$current_date" ]]; then
                echo -e "\e[0;91mDOWNGRADING \e[0;93m$file \e[0;91m- to OLD version.\e[0m"
                rm -f "$file"
                wget -q "$github/$file"
                if [[ "$file" == "start.sh" || "$file" == "ccupdate.sh" ]]; then
                    need_restart=1
                fi
                if [[ "$file" == "bashrc.tmp" ]]; then
                    need_restart=2
                fi
            else
                echo -e "\e[0;92m$file \e[0;93mis up to date.\e[0m"
            fi
        fi
    else
        echo -e "\e[0;91mDownloading \e[0;92m$file \e[0;91m- not exist.\e[0m"
        wget -q "$github/$file"

        if [[ "$file" == "start.sh" || "$file" == "ccupdate.sh" ]]; then
                need_restart=1
        fi
        if [[ "$file" == "bashrc.tmp" ]]; then
                need_restart=2
        fi
    fi
    if [[ "$file" == *.sh ]]; then
        chmod +x "$file"
    fi


if [[ "$need_restart" == 1 ]]; then
    screen -ls | grep -o "[0-9]\+\." | awk "{print }" | xargs -I {} screen -X -S {} quit
    if (screen -list | grep -q -i "ccminer\|Update") then
        killall ccminer;killall screen
    fi
    bash ~/start.sh
    exit 0
fi

done < "$UPDATE_LIST"

exit 0

file=".bashrc"
if [ -f "$file" ]; then
    echo "1111111"
else
    echo "2222222"
fi




    
