#!/system/bin/sh
LOG=/data/local/tmp/deploy_pref.log
: > $LOG
chmod 644 $LOG
echo "=== deploy pref $(date)" >> $LOG
id >> $LOG 2>&1
# backup current packages.xml on device
cp -f /data/system/packages.xml /data/local/tmp/packages.xml.orig
cp -f /data/local/tmp/packages.xml.new /data/system/packages.xml
chown system:system /data/system/packages.xml
chmod 660 /data/system/packages.xml
sync
ls -l /data/system/packages.xml >> $LOG 2>&1
grep -c "preferred-activity" /data/system/packages.xml >> $LOG 2>&1
echo "=== deploy pref done" >> $LOG
