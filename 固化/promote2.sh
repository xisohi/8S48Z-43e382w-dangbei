#!/system/bin/sh
LOG=/data/local/tmp/promote2.log
: > $LOG
chmod 644 $LOG
echo "=== promote2 $(date)" >> $LOG
id >> $LOG 2>&1
mount -o remount,rw /system >> $LOG 2>&1

SRC=/data/app/com.dangbei.tvlauncher-1.apk

# 平铺放置（与原厂 SkyMovie.apk 同目录同级，4.4 只扫描目录下的平铺 APK）
cp -f "$SRC" /system/vendor/app/DangbeiLauncher.apk
cp -f "$SRC" /system/etc/dangbei_base.apk

# 清理上一版的子目录副本
rm -rf /system/vendor/app/DangbeiLauncher

chown root:root /system/vendor/app/DangbeiLauncher.apk /system/etc/dangbei_base.apk
chmod 644 /system/vendor/app/DangbeiLauncher.apk /system/etc/dangbei_base.apk

mount -o remount,ro /system >> $LOG 2>&1
ls -l /system/vendor/app/DangbeiLauncher.apk /system/etc/dangbei_base.apk >> $LOG 2>&1
echo "=== promote2 done" >> $LOG
