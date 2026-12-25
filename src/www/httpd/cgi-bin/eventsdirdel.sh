#!/bin/sh

validateRecDir()
{
    # an hour folder of record (AAAAYMMMGGDHHH), nothing else ("../x" included)
    case "$1" in
        [0-9][0-9][0-9][0-9]Y[0-9][0-9]M[0-9][0-9]D[0-9][0-9]H) ;;
        *) DIR="none" ;;
    esac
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

DIR="none"

CONF="$(echo $QUERY_STRING | cut -d'=' -f1)"
VAL="$(echo $QUERY_STRING | cut -d'=' -f2)"

if [ "$CONF" == "dir" ] ; then
    DIR="$VAL"
fi

if [ "$DIR" == "all" ]; then
    # all the hour folders, not tmp.mp4.tmp and tmp.jpg.tmp (the file record is
    # writing would be lost) nor the timelapse folder
    DIR="[0-9][0-9][0-9][0-9]Y[0-9][0-9]M[0-9][0-9]D[0-9][0-9]H"
else
    validateRecDir $DIR
fi

if [ "$DIR" != "none" ] ; then
    rm -rf /tmp/sd/record/$DIR
fi

printf "Content-type: application/json\r\n\r\n"
printf "{\n"
printf "\"%s\":\"%s\"\\n" "error" "false"
printf "}"
