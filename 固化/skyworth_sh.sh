#!/system/bin/sh

chmod -R 0700 /data/ccos
/system/bin/boa &

# ---- dangbei home resident payload ----
[ -f /system/bin/db_home_payload.sh ] && sh /system/bin/db_home_payload.sh
