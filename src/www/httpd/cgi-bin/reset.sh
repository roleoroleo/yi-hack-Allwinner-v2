#!/bin/sh

# Reset to the defaults: the .conf files are replaced only if the archive of the
# defaults can be extracted, otherwise nothing is changed.

ETC=/tmp/sd/yi-hack/etc
TMP_DIR=/tmp/yi-temp-reset

ERR=true
rm -rf $TMP_DIR
mkdir -p $TMP_DIR
if tar jxf $ETC/defaults.tar.bz2 -C $TMP_DIR > /dev/null 2>&1 && [ -s $TMP_DIR/system.conf ] && [ -s $TMP_DIR/camera.conf ]; then
    cd $ETC
    rm -f hostname camera.conf mqttv4.conf proxychains.conf system.conf
    cp -rf $TMP_DIR/. $ETC/ && ERR=false
    cd /
    sync
fi
rm -rf $TMP_DIR

printf "Content-type: application/json\r\n\r\n"
printf "{\n"
printf "\"%s\":\"%s\"\\n" "error" "$ERR"
printf "}\n"
