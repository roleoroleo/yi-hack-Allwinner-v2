#!/bin/sh

validateRecFile()
{
    # AAAAYMMMGGDHHH/mmMssSdd.mp4, with or without the 2 letters of the event
    D="[0-9][0-9][0-9][0-9]Y[0-9][0-9]M[0-9][0-9]D[0-9][0-9]H"
    F="[0-9][0-9]M[0-9][0-9]S[0-9][0-9].mp4"
    case "$1" in
        $D/$F|$D/[A-Za-z0-9][A-Za-z0-9]$F) ;;
        *) FILE="none" ;;
    esac
}

fbasename()
{
    echo ${1:0:$((${#1} - 4))}
}

YI_HACK_PREFIX="/tmp/sd/yi-hack"

. $YI_HACK_PREFIX/www/cgi-bin/validate.sh

if ! $(validateQueryString $QUERY_STRING); then
    printf "Content-type: application/json\r\n\r\n"
    printf "{\n"
    printf "\"%s\":\"%s\"\\n" "error" "true"
    printf "}\n"
    exit
fi

FILE="none"

CONF="$(echo $QUERY_STRING | cut -d'=' -f1)"
VAL="$(echo $QUERY_STRING | cut -d'=' -f2)"

if [ "$CONF" == "file" ] ; then
    FILE="$VAL"
fi

validateRecFile $FILE

if [ "$FILE" == "none" ] ; then
    printf "Content-type: application/json\r\n\r\n"
    printf "{\n"
    printf "\"%s\":\"%s\"\\n" "error" "true"
    printf "}\n"
    exit
fi

BASE_NAME=$(fbasename "$FILE")
rm -f /tmp/sd/record/$BASE_NAME.mp4
rm -f /tmp/sd/record/$BASE_NAME.jpg

printf "Content-type: application/json\r\n\r\n"

printf "{\n"
printf "\"%s\":\"%s\"\\n" "error" "false"
printf "}\n"
