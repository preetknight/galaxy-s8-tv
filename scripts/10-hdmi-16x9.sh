#!/system/bin/sh
# 1. Always keep DisplayPort in safe Auto-EDID mode (-1) during boot.
#    NEVER hardcode forced_resolution=31 at boot: Samsung's edid_use_default_preset() wipes all
#    other presets, causing 0x0 display -> system_server crash -> Android Recovery on 2-lane or
#    non-4K60 TVs! 99-hdmi-tv.sh safely hot-switches 4096x2160 -> 3840x2160 ONLY when needed.
echo -1 > /sys/class/dp_sec/forced_resolution 2>/dev/null

# 2. Kill hardware vibration motor as early as possible during boot (before Zygote / bootanim / vibrator HAL)
echo 0 > /sys/class/timed_output/vibrator/enable 2>/dev/null
echo 0 > /sys/class/timed_output/vibrator/intensity 2>/dev/null
echo 0 > /sys/class/timed_output/vibrator/force_touch_intensity 2>/dev/null
chmod 0444 /sys/class/timed_output/vibrator/enable /sys/class/timed_output/vibrator/intensity /sys/class/timed_output/vibrator/force_touch_intensity 2>/dev/null
echo -n max77865-haptic > /sys/bus/platform/drivers/max77865-haptic/unbind 2>/dev/null
