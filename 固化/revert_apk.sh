#!/system/bin/sh
# Revert Dangbei system apk to the original signed backup (rollback for patched apk).
LOG=/data/local/tmp/revert_apk.log
: > $LOG
chmod 644 $LOG
id >> $LOG 2>&1
mount -o remount,rw /system >> $LOG 2>&1
if [ -f /data/local/tmp/backup_system_dangbei.apk ]; then
  cp -f /data/local/tmp/backup_system_dangbei.apk /system/vendor/app/DangbeiLauncher.apk
  cp -f /data/local/tmp/backup_system_dangbei.apk /system/etc/dangbei_base.apk
  chown root:root /system/vendor/app/DangbeiLauncher.apk /system/etc/dangbei_base.apk
  chmod 644 /system/vendor/app/DangbeiLauncher.apk /system/etc/dangbei_base.apk
  echo "restored original signed dangbei apk" >> $LOG
else
  echo "NO backup_system_dangbei.apk on device" >> $LOG
fi
mount -o remount,ro /system >> $LOG 2>&1
ls -l /system/vendor/app/DangbeiLauncher.apk /system/etc/dangbei_base.apk >> $LOG 2>&1
echo "=== revert_apk done" >> $LOG
