#!/system/bin/sh
# Revert: restore original boot hook, general_config and clear home props.
LOG=/data/local/tmp/revert.log
: > $LOG
chmod 644 $LOG
mount -o remount,rw /system >> $LOG 2>&1
[ -f /system/bin/skyworth_sh.sh.orig ] && cp -f /system/bin/skyworth_sh.sh.orig /system/bin/skyworth_sh.sh
chmod 755 /system/bin/skyworth_sh.sh
rm -f /system/bin/db_home_payload.sh
[ -f /system/pcfg/8S48Z_E382W/config/general_config.xml.bak ] && cp -f /system/pcfg/8S48Z_E382W/config/general_config.xml.bak /system/pcfg/8S48Z_E382W/config/general_config.xml
chmod 644 /system/pcfg/8S48Z_E382W/config/general_config.xml
setprop persist.service.homepage.pkg ""
setprop persist.service.homepage.cls ""
setprop persist.service.model.pkg ""
setprop persist.service.model.cls ""
setprop persist.sys.custom.pkg ""
setprop persist.sys.custom.cls ""
mount -o remount,ro /system >> $LOG 2>&1
echo "revert done" >> $LOG
