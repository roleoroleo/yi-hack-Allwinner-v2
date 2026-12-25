#!/bin/sh

CONF_FILE="etc/system.conf"
YI_HACK_PREFIX="/tmp/sd/yi-hack"

HOMEVER=$(cat /home/homever)
HV=${HOMEVER:0:2}

get_config()
{
    key=$1
    grep -w $1 $YI_HACK_PREFIX/$CONF_FILE | cut -d "=" -f2-
}

validateRecDir()
{
    # an hour folder of record (AAAAYMMMGGDHHH), nothing else ("../x" included)
    case "$1" in
        [0-9][0-9][0-9][0-9]Y[0-9][0-9]M[0-9][0-9]D[0-9][0-9]H) ;;
        *) DIR="none" ;;
    esac
}

fbasename()
{
    echo ${1:0:$((${#1} - 4))}
}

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

if [ "$CONF" = "dirname" ]; then
     DIR=$VAL
fi

validateRecDir $DIR

if [ "$DIR" = "none" ] ; then
    printf "Content-type: application/json\r\n\r\n"
    printf "{\n"
    printf "\"%s\":\"%s\"\\n" "error" "true"
    printf "}"
    exit
fi

DIRS00="${DIR:0:4}-${DIR:5:2}-${DIR:8:2} ${DIR:11:2}:00"
if [[ $(get_config EVENTS_TIME) == "autodetect" ]] ; then
    DIRS00E=$(date -u -d "$DIRS00" +"%s")
elif [[ $(get_config EVENTS_TIME) == "local" ]] ; then
    DIRS00E=$(date -d "$DIRS00" +"%s")
elif [[ $(get_config EVENTS_TIME) == "gmt" ]] ; then
    DIRS00E=$(date -u -d "$DIRS00" +"%s")
fi
DIRL=$(date +%YY%mM%dD%HH -d "@$DIRS00E")

printf "Content-type: application/json\r\n\r\n"

printf "{"
printf "\"%s\":\"%s\",\\n" "error" "false"
printf "\"date\":\"${DIRL:0:4}-${DIRL:5:2}-${DIRL:8:2}\",\n"
printf "\"records\":[\n"

LIST=`ls -r /tmp/sd/record/$DIR | grep -E '^([A-Za-z0-9]{2})?[0-9]{2}M[0-9]{2}S[0-9]{2}\.mp4$'`
COUNT=`echo "$LIST" | grep -c mp4`
IDX=1
for f in $LIST; do
    if [ ${#f} = 12 ] || [ ${#f} = 14 ]; then
        base_name=$(fbasename "$f")
        if [ -f /tmp/sd/record/$DIR/$base_name.jpg ] && [ -s /tmp/sd/record/$DIR/$base_name.jpg ]; then
            thumbbasename="$base_name.jpg"
        else
            thumbbasename=""
        fi
        printf "{\n"
        if [ ${#f} = 14 ]; then
            printf "\"%s\":\"%s\",\n" "time" "Time: ${DIRL:11:2}:${f:2:2}"
        else
            printf "\"%s\":\"%s\",\n" "time" "Time: ${DIRL:11:2}:${f:0:2}"
        fi
        printf "\"%s\":\"%s\",\n" "filename" "$f"
        printf "\"%s\":\"%s\"\n" "thumbfilename" "$thumbbasename"
        if [ "$IDX" = "$COUNT" ]; then
            printf "}\n"
        else
            printf "},\n"
        fi
        IDX=$(($IDX+1))
    fi
done

printf "]}\n"
