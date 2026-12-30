#!/system/bin/sh
LOG=/data/local/tmp/deploy.log
: > $LOG
chmod 644 $LOG
echo "=== deploy start $(date)" >> $LOG
id >> $LOG 2>&1

mount -o remount,rw /system >> $LOG 2>&1
echo "rw_rc=$?" >> $LOG

# backup originals once
[ -f /system/bin/skyworth_sh.sh.orig ] || cp -f /system/bin/skyworth_sh.sh /system/bin/skyworth_sh.sh.orig
[ -f /system/pcfg/8S48Z_E382W/config/general_config.xml.bak ] || cp -f /system/pcfg/8S48Z_E382W/config/general_config.xml /system/pcfg/8S48Z_E382W/config/general_config.xml.bak

# install resident payload + boot hook
cp -f /data/local/tmp/db_home_payload.sh /system/bin/db_home_payload.sh
cp -f /data/local/tmp/skyworth_sh.sh /system/bin/skyworth_sh.sh
chown root:root /system/bin/db_home_payload.sh /system/bin/skyworth_sh.sh
chmod 755 /system/bin/db_home_payload.sh /system/bin/skyworth_sh.sh

# install patched general_config.xml
cp -f /data/local/tmp/general_config.xml /system/pcfg/8S48Z_E382W/config/general_config.xml
chown root:root /system/pcfg/8S48Z_E382W/config/general_config.xml
chmod 644 /system/pcfg/8S48Z_E382W/config/general_config.xml

mount -o remount,ro /system >> $LOG 2>&1
echo "ro_rc=$?" >> $LOG
echo "=== installed files ===" >> $LOG
ls -l /system/bin/db_home_payload.sh /system/bin/skyworth_sh.sh /system/bin/skyworth_sh.sh.orig >> $LOG 2>&1
grep DEFAULT_HOMEPAGE /system/pcfg/8S48Z_E382W/config/general_config.xml >> $LOG 2>&1
echo "=== deploy done ===" >> $LOG
