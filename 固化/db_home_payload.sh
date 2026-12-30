#!/system/bin/sh
# Resident payload for 8S48Z (MStar Android 4.4): keep Dangbei as default home.
# Runs as root via the skyworth-sh init hook. No USB required.
PKG=com.dangbei.tvlauncher
CLS=com.dangbei.tvlauncher.activity.SplashActivity
LOG=/data/log/db_home_payload.log
mkdir -p /data/log
chmod 755 /data/log

apply_props() {
  setprop persist.service.homepage.pkg "$PKG"
  setprop persist.service.homepage.cls  "$CLS"
  setprop persist.service.model.pkg     "$PKG"
  setprop persist.service.model.cls      "$CLS"
  setprop persist.sys.custom.pkg        "$PKG"
  setprop persist.sys.custom.cls         "$CLS"
}

{
  echo "===== db_home_payload $(date) ====="
  id
  touch /data/ccos/customStart 2>/dev/null

  # restore Dangbei system app from base if wiped (flat APK, 4.4 only scans flat under /system/vendor/app)
  SYSAPK=/system/vendor/app/DangbeiLauncher.apk
  if [ ! -f "$SYSAPK" ] && [ -f /system/etc/dangbei_base.apk ]; then
    mount -o remount,rw /system
    cp -f /system/etc/dangbei_base.apk "$SYSAPK"
    chown root:root "$SYSAPK"
    chmod 644 "$SYSAPK"
    mount -o remount,ro /system
    echo "restored Dangbei system app from base" >> "$LOG"
  fi

  apply_props
  echo "home.pkg=$(getprop persist.service.homepage.pkg)"
  echo "home.cls=$(getprop persist.service.homepage.cls)"
  echo "done"
} > "$LOG" 2>&1

# beat the firmware's delayed reset of persist.service.*
(
  for t in 15 30 50 80 120; do
    sleep $t
    apply_props
    echo "re-applied props at +${t}s" >> "$LOG"
  done
) &
