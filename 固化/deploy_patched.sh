#!/system/bin/sh
LOG=/data/local/tmp/deploy_patched.log
: > $LOG
chmod 644 $LOG
echo "=== deploy patched $(date)" >> $LOG
id >> $LOG 2>&1
mount -o remount,rw /system >> $LOG 2>&1

# TV-side backup of current system apk (PC also holds orig signed backup)
cp -f /system/vendor/app/DangbeiLauncher.apk /data/local/tmp/backup_system_dangbei.apk

# install patched (coocaa HOME + HOME.CC filter) as flat system apk
cp -f /data/local/tmp/dangbei_patched.apk /system/vendor/app/DangbeiLauncher.apk
cp -f /data/local/tmp/dangbei_patched.apk /system/etc/dangbei_base.apk

chown root:root /system/vendor/app/DangbeiLauncher.apk /system/etc/dangbei_base.apk
chmod 644 /system/vendor/app/DangbeiLauncher.apk /system/etc/dangbei_base.apk

mount -o remount,ro /system >> $LOG 2>&1
ls -l /system/vendor/app/DangbeiLauncher.apk /system/etc/dangbei_base.apk >> $LOG 2>&1
echo "=== deploy patched done" >> $LOG
