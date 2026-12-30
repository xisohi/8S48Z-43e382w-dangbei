#!/system/bin/sh
LOG=/data/local/tmp/fix_payload.log
: > $LOG
chmod 644 $LOG
id >> $LOG 2>&1
mount -o remount,rw /system >> $LOG 2>&1
cp -f /data/local/tmp/db_home_payload.sh /system/bin/db_home_payload.sh
chown root:root /system/bin/db_home_payload.sh
chmod 755 /system/bin/db_home_payload.sh
mount -o remount,ro /system >> $LOG 2>&1
ls -l /system/bin/db_home_payload.sh >> $LOG 2>&1
grep -n "SYSAPK\|DangbeiLauncher" /system/bin/db_home_payload.sh >> $LOG 2>&1
echo "=== fix_payload done" >> $LOG
