#!/system/bin/sh
# Complete Plug-and-Play Universal Multi-TV Android TV Box Daemon for Rooted Samsung Galaxy S8
#  - Universal crash-proof Auto-EDID on ANY TV/hub/cable (2-lane 4K30, 1080p, 720p, 4-lane 4K60)
#    + smart 17:9 (4096x2160) -> true 16:9 (3840x2160) hot-switch matching trained link bandwidth
#  - Universal 0-255 -> 16-235 SurfaceFlinger zero-black-crush calibration on HDMI
#  - 60fps "Galaxy TV" boot & HDMI-hotplug animation + cinema bass chime before Glass Launcher
#  - Locked Silent Mode (RINGER_MODE_SILENT=0, zero system/ring/alarm/touch/charging sounds, HDMI media max 15)
#  - Hardware vibrator disabled (max77865-haptic unbound at post-fs-data, sec-vibrator-1-0 stopped, all intensities 0)
#  - Samsung HDMI/DeX system toast blocker + Apple TV / Google TV Zoom+Fade RRO app transitions
#  - HideStatusBar daemon + 6KB kernel Virtual Mouse (Star) + YT/Netflix remap + physical & Wi-Fi Find My Remote
#  - Internal AMOLED hardware POWER_MODE_OFF while HDMI connected (touchscreen digitizer stays 100% intact)
#  - Dynamic 30s auto-sleep when TV/HDMI is off + auto-wake on TV power-on + permanent OS OTA blocker

while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 1; done

# 0. Always ensure DisplayPort starts in safe Auto-EDID mode (-1)
echo -1 > /sys/class/dp_sec/forced_resolution 2>/dev/null

# 1. Immediate HDMI Audio Auto-Heal at boot (fixes Samsung S8 ch_hdmi_audio=67108864 DVI race)
if [ "$(cat /sys/class/switch/hdmi/state 2>/dev/null)" = "1" ]; then
  if ! dumpsys audio 2>/dev/null | grep -A 5 "STREAM_MUSIC:" | grep -q "Devices:.*hdmi"; then
    app_process -Djava.class.path=/data/adb/kiosk/oled_power.dex /system/bin S8OledPower fixhdmi >/dev/null 2>&1
  fi
fi
sleep 1

# 2. Persistent Wireless ADB on port 5555
if [ "$(getprop service.adb.tcp.port)" != "5555" ]; then
  setprop service.adb.tcp.port 5555
  stop adbd && start adbd
fi

# 3. Disable lockscreen & dismiss keyguard
locksettings set-disabled true 2>/dev/null
wm dismiss-keyguard 2>/dev/null
input keyevent 82 2>/dev/null

# 4. Kill vibration HAL, block Samsung HDMI/DeX system toasts, & lock Silent Mode (keep HDMI media at max 15)
appops set android TOAST_WINDOW ignore >/dev/null 2>&1
stop sec-vibrator-1-0 2>/dev/null
echo 0 > /sys/class/timed_output/vibrator/enable 2>/dev/null
echo 0 > /sys/class/timed_output/vibrator/intensity 2>/dev/null
echo 0 > /sys/class/timed_output/vibrator/force_touch_intensity 2>/dev/null
echo -n max77865-haptic > /sys/bus/platform/drivers/max77865-haptic/unbind 2>/dev/null
settings put system VIB_FEEDBACK_MAGNITUDE 0
settings put system VIB_RECVCALL_MAGNITUDE 0
settings put system SEM_VIBRATION_NOTIFICATION_INTENSITY 0
settings put system SEM_VIBRATION_FORCE_TOUCH_INTENSITY 0
settings put system haptic_feedback_enabled 0
settings put system vibrate_when_ringing 0
settings put system sip_key_feedback_vibration 0
settings put system sip_key_feedback_sound 0
settings put system sound_effects_enabled 0
settings put system dtmf_tone 0
settings put system lockscreen_sounds_enabled 0
settings put global charging_sounds_enabled 0
app_process -Djava.class.path=/data/adb/kiosk/oled_power.dex /system/bin S8OledPower silent >/dev/null 2>&1

# 5. TV Box UI & System Defaults
wm size 2560x1440
wm density 420
settings put system accelerometer_rotation 0
settings put system user_rotation 0
settings put global navigation_bar_gesture_while_hidden 1
settings put global navigation_bar_gesture_hint 0
settings put global policy_control immersive.full=*
settings put system volume_music_hdmi 15
# Enable crisp 60fps Apple TV / Google TV Zoom+Fade RRO transitions
settings put global window_animation_scale 1.0
settings put global transition_animation_scale 1.0
settings put global animator_duration_scale 1.0
# Turn off unused NFC radio
svc nfc disable 2>/dev/null

# 6. Set GalaxyTVSplash HomeRouter as default HOME (plays Galaxy TV animation on boot before Glass Launcher)
#    and set LeanKeyboard as default IME
cmd package set-home-activity com.preetknight.galaxytvsplash/.HomeRouterActivity >/dev/null 2>&1
ime enable org.liskovsoft.androidtv.rukeyboard/com.liskovsoft.leankeyboard.ime.LeanbackImeService >/dev/null 2>&1
ime set org.liskovsoft.androidtv.rukeyboard/com.liskovsoft.leankeyboard.ime.LeanbackImeService >/dev/null 2>&1

# 7. Permanent OS OTA Blocker (protects Magisk root; Play Store app updates stay unaffected) & hide System Tracing
settings put global ota_disable_automatic_update 1 2>/dev/null
pm disable-user --user 0 com.wssyncmldm >/dev/null 2>&1
pm disable-user --user 0 com.android.traceur >/dev/null 2>&1
for comp in \
    com.google.android.gms/.update.SystemUpdateService \
    com.google.android.gms/.update.SystemUpdateGcmTaskService \
    com.google.android.gms/.update.SystemUpdatePersistentListenerService \
    com.google.android.gms/.update.SystemUpdateActivity \
    com.google.android.gms/.update.OtaSuggestionActivity \
    com.google.android.gms/.update.phone.PopupDialog; do
  pm disable "$comp" >/dev/null 2>&1
done

# 8. Launch Background TV Box Daemons
if ! ps -ef 2>/dev/null | grep -v grep | grep -q "HideStatusBar"; then
  nohup app_process -Djava.class.path=/data/adb/kiosk/hide_statusbar.dex /system/bin HideStatusBar >/data/local/tmp/hide_sb.log 2>&1 </dev/null &
fi
if ! pidof tv_mouse >/dev/null 2>&1; then
  nohup /data/adb/kiosk/tv_mouse >/dev/null 2>&1 </dev/null &
fi
if ! pidof fmr_beacon >/dev/null 2>&1; then
  nohup /data/adb/kiosk/fmr_beacon >/dev/null 2>&1 </dev/null &
fi
if ! ps -ef 2>/dev/null | grep -v grep | grep -q "busybox httpd -p 8765"; then
  /data/adb/magisk/busybox httpd -p 8765 -h /data/adb/kiosk/find_remote
fi

# 9. Smart Cinema-4K (4096x2160 17:9) -> True 16:9 UHD (3840x2160) Safe Hot-Switcher
#    - Runs ONLY if Auto-EDID actually negotiated 4096x2160 (e.g. LG OLED G5/C-series)
#    - Picks the exact same pixel-clock 3840x2160 preset (594 MHz for 50/60Hz, 297 MHz for 24/25/30Hz)
#      so it is mathematically guaranteed to fit within the trained DP lane bandwidth (2 or 4 lanes)
#    - Immediately resets forced_resolution back to -1 (Auto-EDID) once 3840x2160 locks in;
#      kernel returns without HPD flicker, so current 16:9 session stays rock-solid while ANY
#      subsequent hot-swap to another TV/adapter ALWAYS starts in safe Auto-EDID mode!
fix_cinema_4k_to_16x9() {
  _t=0
  HDMI_INFO=""
  while [ "$_t" -lt 8 ]; do
    HDMI_INFO=$(dumpsys display 2>/dev/null | grep 'DisplayDeviceInfo{' | grep 'uniqueId="local:1"' | head -n 1)
    if [ -n "$HDMI_INFO" ]; then break; fi
    sleep 0.5
    _t=$((_t + 1))
  done
  [ -z "$HDMI_INFO" ] && return

  # Only act if TV actually came up in 17:9 4096x2160 (leaves 3840x2160, 1920x1080, 1280x720 untouched!)
  echo "$HDMI_INFO" | grep -q '4096 x 2160' || return

  _MODE=$(echo "$HDMI_INFO" | sed -n 's/.*modeId \([0-9][0-9]*\).*/\1/p')
  _FPS=$(echo "$HDMI_INFO" | sed -n "s/.*id=${_MODE}, width=4096, height=2160, fps=\([0-9][0-9]*\).*/\1/p")
  [ -z "$_FPS" ] && _FPS=$(echo "$HDMI_INFO" | sed -n 's/.*width=4096, height=2160, fps=\([0-9][0-9]*\).*/\1/p')
  [ -z "$_FPS" ] && return

  _PRESET=""
  if [ "$_FPS" -ge 55 ]; then
    _PRESET=31   # 3840x2160p@60 (594 MHz)
  elif [ "$_FPS" -ge 45 ]; then
    _PRESET=30   # 3840x2160p@50 (594 MHz)
  elif [ "$_FPS" -ge 28 ]; then
    _PRESET=25   # 3840x2160p@30 (297 MHz, safe on 2-lane HBR2)
  elif [ "$_FPS" -ge 25 ]; then
    _PRESET=24   # 3840x2160p@25 (297 MHz)
  elif [ "$_FPS" -ge 23 ]; then
    _PRESET=23   # 3840x2160p@24 (297 MHz)
  fi
  [ -z "$_PRESET" ] && return

  # Trigger kernel's built-in 100ms virtual HPD hot-switch to 16:9 UHD
  echo "$_PRESET" > /sys/class/dp_sec/forced_resolution 2>/dev/null

  # Wait up to 5s for 3840 x 2160 to become active
  _t=0
  while [ "$_t" -lt 10 ]; do
    sleep 0.5
    if dumpsys display 2>/dev/null | grep 'DisplayDeviceInfo{' | grep 'uniqueId="local:1"' | grep -q '3840 x 2160'; then
      break
    fi
    _t=$((_t + 1))
  done

  # Immediately disarm forced_resolution back to Auto-EDID (-1) without disturbing active link
  echo -1 > /sys/class/dp_sec/forced_resolution 2>/dev/null
}

# 10. Prevent duplicate watcher instances
PIDFILE=/dev/hdmi_tv_watcher.pid
if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  exit 0
fi
echo $$ > "$PIDFILE"

PREV_HDMI="init"
OLED_TICK=0

while true; do
  MON=$(cat /sys/class/switch/hdmi/state 2>/dev/null)
  if [ "$MON" = "1" ]; then
    CUR_HDMI="connected"
  else
    CUR_HDMI="disconnected"
  fi

  if [ "$CUR_HDMI" != "$PREV_HDMI" ]; then
    if [ "$CUR_HDMI" = "connected" ]; then
      settings put global stay_on_while_plugged_in 7
      settings put system screen_off_timeout 2147483647
      input keyevent KEYCODE_WAKEUP 2>/dev/null
      wm dismiss-keyguard 2>/dev/null
      settings put system screen_brightness_mode 0
      settings put system screen_brightness 1
      wm size 2560x1440
      wm density 420

      # Upgrade 17:9 Cinema 4K (4096x2160) -> true 16:9 UHD (3840x2160) safely if needed
      fix_cinema_4k_to_16x9

      app_process -Djava.class.path=/data/adb/kiosk/oled_power.dex /system/bin S8OledPower silent >/dev/null 2>&1
      if ! dumpsys audio 2>/dev/null | grep -A 5 "STREAM_MUSIC:" | grep -q "Devices:.*hdmi"; then
        app_process -Djava.class.path=/data/adb/kiosk/oled_power.dex /system/bin S8OledPower fixhdmi >/dev/null 2>&1
      fi

      # Universal Zero-Black-Crush HDMI Calibration: map Full 0-255 -> Limited 16-235 in SurfaceFlinger
      # so EVERY TV on "Video Range = Auto" gets 0.000-nit pure OLED blacks & full shadow/grey detail
      service call SurfaceFlinger 1015 i32 1 \
        f 0.85882354 f 0 f 0 f 0 \
        f 0 f 0.85882354 f 0 f 0 \
        f 0 f 0 f 0.85882354 f 0 \
        f 0.06274510 f 0.06274510 f 0.06274510 f 1.0 >/dev/null 2>&1

      if [ "$PREV_HDMI" = "disconnected" ]; then
        # Fresh HDMI hotplug / TV power-on: launch Galaxy TV 60fps splash (it self-waits 2.8s for stable HDMI+audio!)
        am start -n com.preetknight.galaxytvsplash/.SplashActivity >/dev/null 2>&1
      fi

      # Wait until Galaxy TV splash finishes (up to 14s) before powering OFF internal AMOLED hardware
      _w=0
      while [ "$_w" -lt 14 ]; do
        sleep 1
        _w=$((_w + 1))
        if ! dumpsys activity activities 2>/dev/null | grep -q "mResumedActivity:.*galaxytvsplash"; then
          if [ "$_w" -ge 3 ]; then break; fi
        fi
      done

      if [ "$(cat /sys/class/switch/hdmi/state 2>/dev/null)" = "1" ]; then
        app_process -Djava.class.path=/data/adb/kiosk/oled_power.dex /system/bin S8OledPower off >/dev/null 2>&1
      fi
    else
      # TV unplugged / turned OFF: guarantee Auto-EDID (-1), restore full 0-255 range, OLED on, 30s auto-sleep
      echo -1 > /sys/class/dp_sec/forced_resolution 2>/dev/null
      service call SurfaceFlinger 1015 i32 0 >/dev/null 2>&1
      app_process -Djava.class.path=/data/adb/kiosk/oled_power.dex /system/bin S8OledPower on >/dev/null 2>&1
      settings put system screen_brightness 120
      settings put system screen_brightness_mode 1
      settings put global stay_on_while_plugged_in 0
      settings put system screen_off_timeout 30000
    fi
    PREV_HDMI="$CUR_HDMI"
  fi

  # Self-heal HDMI Audio routing & Internal AMOLED OFF lock while HDMI is connected
  if [ "$CUR_HDMI" = "connected" ]; then
    if ! dumpsys audio 2>/dev/null | grep -A 5 "STREAM_MUSIC:" | grep -q "Devices:.*hdmi"; then
      app_process -Djava.class.path=/data/adb/kiosk/oled_power.dex /system/bin S8OledPower fixhdmi >/dev/null 2>&1
    fi
    OLED_TICK=$((OLED_TICK + 1))
    if [ "$OLED_TICK" -ge 2 ]; then
      OLED_TICK=0
      if ! dumpsys activity activities 2>/dev/null | grep -q "mResumedActivity:.*galaxytvsplash"; then
        if dumpsys SurfaceFlinger 2>/dev/null | grep "type=0, hwcId=0" | grep -q "powerMode=2"; then
          app_process -Djava.class.path=/data/adb/kiosk/oled_power.dex /system/bin S8OledPower off >/dev/null 2>&1
        fi
      fi
    fi
  else
    OLED_TICK=0
  fi

  # Self-heal Silent Mode lock if anything ever changes ringer mode away from 0
  if [ "$(settings get global mode_ringer 2>/dev/null)" != "0" ]; then
    app_process -Djava.class.path=/data/adb/kiosk/oled_power.dex /system/bin S8OledPower silent >/dev/null 2>&1
  fi

  # Self-heal HideStatusBar, tv_mouse, fmr_beacon
  if [ -n "$(pidof com.android.systemui 2>/dev/null)" ] && \
     dumpsys statusbar 2>/dev/null | grep -q "mDisabled1=0x0$"; then
    for p in $(ps -ef 2>/dev/null | grep "HideStatusBar" | grep -v grep | awk '{print $2}'); do
      kill "$p" 2>/dev/null
    done
    nohup app_process -Djava.class.path=/data/adb/kiosk/hide_statusbar.dex /system/bin HideStatusBar >/data/local/tmp/hide_sb.log 2>&1 </dev/null &
  fi
  if ! pidof tv_mouse >/dev/null 2>&1; then
    nohup /data/adb/kiosk/tv_mouse >/dev/null 2>&1 </dev/null &
  fi
  if ! pidof fmr_beacon >/dev/null 2>&1; then
    nohup /data/adb/kiosk/fmr_beacon >/dev/null 2>&1 </dev/null &
  fi

  sleep 3
done
