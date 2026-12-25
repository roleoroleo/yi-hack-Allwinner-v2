#!/bin/sh

removedoublequotes(){
  echo "$(sed 's/^"//g;s/"$//g')"
}

YI_HACK_PREFIX="/tmp/sd/yi-hack"

. $YI_HACK_PREFIX/www/cgi-bin/validate.sh

if ! $(validateQueryString $QUERY_STRING); then
    printf "Content-type: application/json\r\n\r\n"
    printf "{\n"
    printf "\"%s\":\"%s\"\\n" "error" "true"
    printf "}"
    exit
fi

ACTION="none"

PARAM="$(echo $QUERY_STRING | cut -d'=' -f1)"
VAL="$(echo $QUERY_STRING | cut -d'=' -f2)"
PWD=""
PWD2=""

if [ "$PARAM" == "action" ]; then
     ACTION=$VAL
fi

if [ $ACTION == "scan" ]; then

    printf "Content-type: application/json\r\n\r\n"
    # iwlist writes the special bytes of the names as \xNN; jq writes the names
    # as JSON strings (quotes, backslashes, ...). Hidden networks are skipped.
    iwlist wlan0 scan | sed -n 's/^[ \t]*ESSID:"\(.*\)"[ \t]*$/\1/p' | \
        sed 's/\\/\\\\/g; s/\\\\x\([0-9A-Fa-f][0-9A-Fa-f]\)/\\x\1/g; s/\\x00//g; /^ *$/d' | \
        while IFS= read -r l; do printf '%b\n' "$l"; done | \
        jq -R -s -c '{wifi: (split("\n") | map(select(. != "")) + [""])}'

elif [ $ACTION == "save" ]; then

    read -r POST_DATA
    rm -f /tmp/configure_wifi.cfg

    # Validate json
    VALID=$(echo "$POST_DATA" | jq -e . >/dev/null 2>&1; echo $?)
    if [ "$VALID" != "0" ]; then
        printf "Content-type: application/json\r\n\r\n"
        printf "{\n"
        printf "\"%s\":\"%s\"\\n" "error" "true"
        printf "}"
        exit
    fi
    KEYS=$(echo "$POST_DATA" | jq keys_unsorted[])
    for KEY in $KEYS; do
        KEY=$(echo $KEY | removedoublequotes)
        VALUE=$(echo "$POST_DATA" | jq -r .$KEY)
        if [ $KEY == "WIFI_ESSID" ]; then
            KEY="wifi_ssid"
            echo "$KEY=$VALUE" >> /tmp/configure_wifi.cfg
        elif [ $KEY == "WIFI_PASSWORD" ]; then
            PWD=$VALUE
            KEY="wifi_psk"
            echo "$KEY=$VALUE" >> /tmp/configure_wifi.cfg
        elif [ $KEY == "WIFI_PASSWORD2" ]; then
            PWD2=$VALUE
        fi
    done

    MESSAGE=""
    if [ "$PWD" != "$PWD2" ]; then
        MESSAGE="passwords don't match"
    elif ! OUT=$($YI_HACK_PREFIX/script/configure_wifi.sh 2> /dev/null); then
        MESSAGE=$(echo "$OUT" | sed -n 's/^error: //p')
        [ -n "$MESSAGE" ] || MESSAGE="generic error"
    fi
    sleep 1
    rm -f /tmp/configure_wifi.cfg

    if [ -z "$MESSAGE" ]; then
        printf "Content-type: application/json\r\n\r\n"
        printf "{\n"
        printf "\"%s\":\"%s\"\\n" "error" "false"
        printf "}"
    else
        printf "Content-type: application/json\r\n\r\n"
        printf "{\n"
        printf "\"%s\":\"%s\",\n" "error" "true"
        printf "\"%s\":\"%s\"\n" "message" "$MESSAGE"
        printf "}"
    fi

fi
