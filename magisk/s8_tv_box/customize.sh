#!/sbin/sh
# Ensure exact Android 9 vendor_overlay_file SELinux label on SamsungTVAnimationsOverlay.apk
set_perm_recursive "$MODPATH" 0 0 0755 0644
if [ -f "$MODPATH/system/vendor/overlay/SamsungTVAnimationsOverlay.apk" ]; then
  chcon u:object_r:vendor_overlay_file:s0 "$MODPATH/system/vendor/overlay/SamsungTVAnimationsOverlay.apk" 2>/dev/null || true
fi
