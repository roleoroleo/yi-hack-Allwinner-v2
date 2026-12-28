#!/bin/sh
# Should be called with the path to the jpgs to be converted as first argument
# resolution of the jpgs as the second argument, optional fps as third
# The jpgs are removed only if the video has been completely written.

if [ $# -le 1 ]; then
	echo "usage: $0 path_to_jpgs resolution_of_jpgs [fps]"
	exit 1
fi

path_jpgs=$1
resolution_jpgs=$2
fps_jpgs=10

if [ $# -eq 3 ]; then
	fps_jpgs=$3
fi

pid_file="/tmp/create_avi.pid"
list_file="/tmp/create_avi.list"
empty_file="/tmp/create_avi.empty"
tmp_video="$path_jpgs/.Video.avi.tmp"

cd "$path_jpgs" || exit 1

# only one conversion at a time
if [ -f $pid_file ] && kill -0 "$(cat $pid_file)" 2>/dev/null; then
	echo "another conversion is running"
	exit 1
fi
echo $$ > $pid_file

# copies of the jpgs left by the old versions of this script
rm -rf /tmp/sd/.jpgs*

# list of the jpgs, in ascending order; the ones taken from now on are left for the next video
: > $list_file
: > $empty_file
count=0
ls "$path_jpgs" | grep -E '\.jpe?g$' | sort -n > $list_file.all
while read -r file; do
	if [ -s "$path_jpgs/$file" ]; then
		echo "$path_jpgs/$file" >> $list_file
		count=$((count+1))
	else
		echo "$path_jpgs/$file" >> $empty_file
	fi
done < $list_file.all

# calling the program!
ret=0
if [ $count -gt 0 ]; then
	if avimake -r $resolution_jpgs -l $list_file -n $count -s $fps_jpgs -o "$tmp_video" &&
		mv "$tmp_video" "$path_jpgs/$(date +%Y-%m-%d_%H-%M-00).avi"; then
		# remove processed files
		while read -r file; do
			rm -f "$file"
		done < $list_file
	else
		echo "video not created, the jpgs are kept"
		rm -f "$tmp_video"
		ret=1
	fi
fi

# remove the empty jpgs (failed captures)
while read -r file; do
	[ -s "$file" ] || rm -f "$file"
done < $empty_file

# cleanup
rm -f $list_file $list_file.all $empty_file $pid_file
exit $ret
