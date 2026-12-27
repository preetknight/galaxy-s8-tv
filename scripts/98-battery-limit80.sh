#!/system/bin/sh
# Battery Charge Limiter for Galaxy S8 TV Box: Stop at 80%, Resume at 75%
STOP_PCT=80
START_PCT=75
BAT=/sys/class/power_supply/battery

while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 5; done
sleep 5

# Ensure store_mode is off so our 80%/75% threshold controls charging cleanly
echo 0 > $BAT/store_mode 2>/dev/null

# Prevent duplicate instances
PIDFILE=/dev/battery_limit80.pid
if [ -f "$PIDFILE" ] && kill -0 "$(cat $PIDFILE)" 2>/dev/null; then
  exit 0
fi
echo $$ > "$PIDFILE"

while true; do
  CAP=$(cat $BAT/capacity 2>/dev/null)
  SLATE=$(cat $BAT/batt_slate_mode 2>/dev/null)
  if [ -n "$CAP" ]; then
    if [ "$CAP" -ge "$STOP_PCT" ] && [ "$SLATE" != "1" ]; then
      echo 1 > $BAT/batt_slate_mode
    elif [ "$CAP" -le "$START_PCT" ] && [ "$SLATE" != "0" ]; then
      echo 0 > $BAT/batt_slate_mode
    fi
  fi
  sleep 30
done
