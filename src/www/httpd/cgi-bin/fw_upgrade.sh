#!/bin/sh

export PATH=/usr/bin:/usr/sbin:/bin:/sbin:/home/base/tools:/home/app/localbin:/home/base:/tmp/sd/yi-hack/bin:/tmp/sd/yi-hack/sbin:/tmp/sd/yi-hack/usr/bin:/tmp/sd/yi-hack/usr/sbin
export LD_LIBRARY_PATH=/lib:/usr/lib:/home/lib:/home/qigan/lib:/home/app/locallib:/tmp/sd:/tmp/sd/gdb:/tmp/sd/yi-hack/lib

YI_HACK_PREFIX="/tmp/sd/yi-hack"
FW_REPO="roleoroleo/yi-hack-Allwinner-v2"    # GitHub repository of the releases

. $YI_HACK_PREFIX/www/cgi-bin/validate.sh

# Return 0 if the release $1 is newer than the installed version $2.
# Versions are X.Y.Z with an optional suffix (X.Y.Z-<git hash>): a suffix marks
# a beta build, older than the plain X.Y.Z release with the same numbers.
version_newer()
{
    awk -v r="$1" -v i="$2" 'BEGIN {
        sub(/^v/, "", r); sub(/^v/, "", i)
        rb = r; sub(/-.*/, "", rb)
        ib = i; sub(/-.*/, "", ib)
        if (rb !~ /^[0-9]+(\.[0-9]+)*$/ || ib !~ /^[0-9]+(\.[0-9]+)*$/) exit 1
        n = split(rb, a, "."); m = split(ib, b, ".")
        if (m > n) n = m
        for (k = 1; k <= n; k++) {
            if (a[k] + 0 > b[k] + 0) exit 0
            if (a[k] + 0 < b[k] + 0) exit 1
        }
        if (r == rb && i != ib) exit 0
        exit 1
    }'
}

if ! $(validateQueryString $QUERY_STRING); then
    printf "Content-type: application/json\r\n\r\n"
    printf "{\n"
    printf "\"%s\":\"%s\"\\n" "error" "true"
    printf "}"
    exit
fi

NAME="$(echo $QUERY_STRING | cut -d'=' -f1)"
VAL="$(echo $QUERY_STRING | cut -d'=' -f2)"

if [ "$NAME" != "get" ] ; then
    exit
fi

if [ "$VAL" == "info" ] ; then
    printf "Content-type: application/json\r\n\r\n"

    MODEL_SUFFIX=`cat $YI_HACK_PREFIX/model_suffix`
    FW_VERSION=`cat $YI_HACK_PREFIX/version`
    LATEST_FW=`/tmp/sd/yi-hack/usr/bin/wget -O -  https://api.github.com/repos/$FW_REPO/releases/latest 2>&1 | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/'`
    if [ -f /tmp/sd/${MODEL_SUFFIX}_x.x.x.tgz ]; then
        LOCAL_FW="true"
    else
        LOCAL_FW="false"
    fi
    if [ -n "$LATEST_FW" ] && version_newer "$LATEST_FW" "$FW_VERSION"; then
        UPGRADE="true"
    else
        UPGRADE="false"
    fi

    printf "{\n"
    printf "\"%s\":\"%s\",\n" "error" "false"
    printf "\"%s\":\"%s\",\n" "fw_version"      "$FW_VERSION"
    printf "\"%s\":\"%s\",\n" "latest_fw"       "$LATEST_FW"
    printf "\"%s\":%s,\n" "upgrade"              "$UPGRADE"
    printf "\"%s\":%s\n" "local_fw"             "$LOCAL_FW"
    printf "}"

elif [ "$VAL" == "upgrade" ] ; then

    FREE_SD=$(df | grep -m1 '/tmp/sd' | grep mmc | awk '{print $4}')
    if [ -z "$FREE_SD" ]; then
        printf "Content-type: text/html\r\n\r\n"
        printf "No SD detected."
        exit
    fi

    if [ $FREE_SD -lt 100000 ]; then
        printf "Content-type: text/html\r\n\r\n"
        printf "No space left on SD."
        exit
    fi

    # Stop without rebooting: remove the partial upgrade, give back a local
    # archive to the SD and report the error to the caller
    upgrade_failed()
    {
        cd /tmp/sd
        if [ "$LATEST_FW" == "x.x.x" ] && [ -f /tmp/sd/.fw_upgrade/${MODEL_SUFFIX}_x.x.x.tgz ]; then
            mv /tmp/sd/.fw_upgrade/${MODEL_SUFFIX}_x.x.x.tgz /tmp/sd/
        fi
        rm -rf /tmp/sd/.fw_upgrade
        rm -rf /tmp/sd/.fw_upgrade.conf
        sync
        printf "Content-type: text/html\r\n\r\n"
        printf "%s" "$1"
        exit
    }

    # Clean old upgrades
    rm -rf /tmp/sd/.fw_upgrade
    rm -rf /tmp/sd/.fw_upgrade.conf

    mkdir -p /tmp/sd/.fw_upgrade
    mkdir -p /tmp/sd/.fw_upgrade.conf
    cd /tmp/sd/.fw_upgrade

    MODEL_SUFFIX=`cat $YI_HACK_PREFIX/model_suffix`
    FW_VERSION=`cat $YI_HACK_PREFIX/version`
    if [ -f /tmp/sd/${MODEL_SUFFIX}_x.x.x.tgz ]; then
        mv /tmp/sd/${MODEL_SUFFIX}_x.x.x.tgz /tmp/sd/.fw_upgrade/${MODEL_SUFFIX}_x.x.x.tgz
        LATEST_FW="x.x.x"
    else
        LATEST_FW=`/tmp/sd/yi-hack/usr/bin/wget -O -  https://api.github.com/repos/$FW_REPO/releases/latest 2>&1 | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/'`
        if [ -z "$LATEST_FW" ]; then
            upgrade_failed "Firmware release not available."
        fi
        if ! version_newer "$LATEST_FW" "$FW_VERSION"; then
            upgrade_failed "No new firmware available."
        fi

        if ! /tmp/sd/yi-hack/usr/bin/wget https://github.com/$FW_REPO/releases/download/$LATEST_FW/${MODEL_SUFFIX}_${LATEST_FW}.tgz > /dev/null 2>&1; then
            upgrade_failed "Unable to download firmware file."
        fi
    fi
    FW_FILE=${MODEL_SUFFIX}_${LATEST_FW}.tgz
    if [ ! -s $FW_FILE ]; then
        upgrade_failed "Unable to download firmware file."
    fi

    # Check the archive before touching anything: tar reads it to the end,
    # so a truncated or corrupted download fails the gzip check
    if ! tar ztf $FW_FILE > /tmp/sd/.fw_upgrade.list 2>/dev/null; then
        rm -f /tmp/sd/.fw_upgrade.list
        upgrade_failed "Firmware file is corrupted."
    fi
    if ! grep -q "^yi-hack/model_suffix$" /tmp/sd/.fw_upgrade.list; then
        rm -f /tmp/sd/.fw_upgrade.list
        upgrade_failed "Firmware file is not valid."
    fi
    rm -f /tmp/sd/.fw_upgrade.list

    # Backup configuration. The defaults (used by reset.sh) come from the new
    # release; at the first start check_conf.sh adds the new keys to the .conf files
    cp -rf $YI_HACK_PREFIX/etc/* /tmp/sd/.fw_upgrade.conf/
    rm -f /tmp/sd/.fw_upgrade.conf/defaults.tar.*

    # Prepare new hack. The upgrade flag is removed after the extraction and
    # written again as the last step: a power loss before that point leaves
    # an upgrade that system.sh ignores.
    if ! tar zxf $FW_FILE > /dev/null 2>&1; then
        upgrade_failed "Unable to extract firmware file."
    fi
    rm -f /tmp/sd/.fw_upgrade/yi-hack/fw_upgrade_in_progress
    if [ "`cat /tmp/sd/.fw_upgrade/yi-hack/model_suffix 2>/dev/null`" != "$MODEL_SUFFIX" ]; then
        upgrade_failed "Firmware file is for another camera model."
    fi
    rm -f $FW_FILE
    mkdir -p /tmp/sd/.fw_upgrade/yi-hack/etc
    if ! cp -rf /tmp/sd/.fw_upgrade.conf/. /tmp/sd/.fw_upgrade/yi-hack/etc/; then
        upgrade_failed "Unable to restore the configuration."
    fi

    # The new release is complete: replace the old Factory folder and arm the
    # upgrade for the next boot
    rm -rf /tmp/sd/Factory
    rm -rf /tmp/sd/newhome
    sync
    touch /tmp/sd/.fw_upgrade/yi-hack/fw_upgrade_in_progress

    # Report the status to the caller
    printf "Content-type: text/html\r\n\r\n"
    printf "Download completed, rebooting and upgrading."

    sync
    sync
    sync
    sleep 1
    reboot
fi
