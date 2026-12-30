#!/system/bin/sh
LOG=/data/local/tmp/promote.log
: > $LOG
chmod 644 $LOG
echo "=== promote $(date)" >> $LOG
id >> $LOG 2>&1
mount -o remount,rw /system >> $LOG 2>&1

SRC=/data/app/com.dangbei.tvlauncher-1.apk
SYSAPP=/system/vendor/app/DangbeiLauncher
mkdir -p "$SYSAPP"
cp -f "$SRC" "$SYSAPP/DangbeiLauncher.apk"
cp -f "$SRC" /system/etc/dangbei_base.apk
chown root:root "$SYSAPP" "$SYSAPP/DangbeiLauncher.apk" /system/etc/dangbei_base.apk
chmod 755 "$SYSAPP"
chmod 644 "$SYSAPP/DangbeiLauncher.apk" /system/etc/dangbei_base.apk

mount -o remount,ro /system >> $LOG 2>&1
ls -l "$SYSAPP" /system/etc/dangbei_base.apk >> $LOG 2>&1
echo "=== promote done" >> $LOG
