#!/usr/bin/env bash
# One-command ADB installer for Galaxy S8 TV Box (SM-G950F / dreamlte, Android 9, Magisk root)
# Usage:
#   ./install.sh                  # auto-detect single connected ADB device
#   ./install.sh -s <serial|ip>   # target a specific ADB device (recommended!)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

ADB=(adb)
if [ "${1:-}" = "-s" ] && [ -n "${2:-}" ]; then
  ADB=(adb -s "$2")
fi

echo "==> Verifying ADB & Magisk root access..."
MODEL=$("${ADB[@]}" shell getprop ro.product.model | tr -d '\r')
API=$("${ADB[@]}" shell getprop ro.build.version.sdk | tr -d '\r')
echo "    Target device: $MODEL (Android API $API)"
"${ADB[@]}" shell 'su -c "id"' | grep -q "uid=0" || { echo "ERROR: Magisk root required!"; exit 1; }

echo "==> [1/5] Installing APKs (GalaxyTVSplash & TvRemoteIrSetup)..."
"${ADB[@]}" install -r build/GalaxyTVSplash.apk
"${ADB[@]}" install -r build/TvRemoteIrSetup_S8.apk

echo "==> [2/5] Deploying /data/adb/kiosk/ daemons, DEX helpers, & Find My Remote web UI..."
"${ADB[@]}" shell 'su -c "mkdir -p /data/adb/kiosk/find_remote/cgi-bin /data/adb/post-fs-data.d /data/adb/service.d"'
for f in oled_power.dex hide_statusbar.dex tv_mouse fmr_beacon; do
  "${ADB[@]}" push "build/$f" "/data/local/tmp/$f" >/dev/null
  "${ADB[@]}" shell "su -c 'cp /data/local/tmp/$f /data/adb/kiosk/$f && rm -f /data/local/tmp/$f'"
done
"${ADB[@]}" shell 'su -c "chmod 0755 /data/adb/kiosk/tv_mouse /data/adb/kiosk/fmr_beacon && chmod 0644 /data/adb/kiosk/oled_power.dex /data/adb/kiosk/hide_statusbar.dex"'

"${ADB[@]}" push remote/find_remote/index.html /data/local/tmp/fmr_index.html >/dev/null
"${ADB[@]}" push remote/find_remote/cgi-bin/ring /data/local/tmp/fmr_ring >/dev/null
"${ADB[@]}" push remote/find_remote/cgi-bin/stop /data/local/tmp/fmr_stop >/dev/null
"${ADB[@]}" shell 'su -c "mv /data/local/tmp/fmr_index.html /data/adb/kiosk/find_remote/index.html && mv /data/local/tmp/fmr_ring /data/adb/kiosk/find_remote/cgi-bin/ring && mv /data/local/tmp/fmr_stop /data/adb/kiosk/find_remote/cgi-bin/stop && chmod 0755 /data/adb/kiosk/find_remote/cgi-bin/ring /data/adb/kiosk/find_remote/cgi-bin/stop"'

echo "==> [3/5] Installing Magisk module (s8_tv_box: keylayouts, RRO animations, silent UI sounds)..."
"${ADB[@]}" push build/s8_tv_box_magisk.zip /data/local/tmp/s8_tv_box_magisk.zip >/dev/null
"${ADB[@]}" shell 'su -c "magisk --install-module /data/local/tmp/s8_tv_box_magisk.zip && rm -f /data/local/tmp/s8_tv_box_magisk.zip"'
"${ADB[@]}" shell 'su -c "chcon u:object_r:vendor_overlay_file:s0 /data/adb/modules/s8_tv_box/system/vendor/overlay/SamsungTVAnimationsOverlay.apk 2>/dev/null || true"'

echo "==> [4/5] Deploying boot & service scripts (10-hdmi-16x9.sh, 98-battery-limit80.sh, 99-hdmi-tv.sh)..."
"${ADB[@]}" push scripts/10-hdmi-16x9.sh /data/local/tmp/10-hdmi-16x9.sh >/dev/null
"${ADB[@]}" push scripts/98-battery-limit80.sh /data/local/tmp/98-battery-limit80.sh >/dev/null
"${ADB[@]}" push scripts/99-hdmi-tv.sh /data/local/tmp/99-hdmi-tv.sh >/dev/null
"${ADB[@]}" shell 'su -c "mv /data/local/tmp/10-hdmi-16x9.sh /data/adb/post-fs-data.d/10-hdmi-16x9.sh && mv /data/local/tmp/98-battery-limit80.sh /data/adb/service.d/98-battery-limit80.sh && mv /data/local/tmp/99-hdmi-tv.sh /data/adb/service.d/99-hdmi-tv.sh && chmod 0755 /data/adb/post-fs-data.d/10-hdmi-16x9.sh /data/adb/service.d/98-battery-limit80.sh /data/adb/service.d/99-hdmi-tv.sh"'

echo "==> [5/5] Done! Reboot your Galaxy S8 to activate the Magisk module, RRO animations, and boot scripts:"
echo "    ${ADB[*]} reboot"
