#!/system/bin/sh

while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 2
done

# Fix SELinux
magiskpolicy --live "permissive system_suspend" 2>/dev/null

# Force s2idle
echo s2idle > /sys/power/mem_sleep 2>/dev/null

# Disable Doze
settings put global device_idle_enabled 0 2>/dev/null
settings put global device_idle_light_enabled 0 2>/dev/null
settings put global low_power 0 2>/dev/null
settings put global stay_on_while_plugged_in 3 2>/dev/null

# Background watchdog to enforce s2idle
(
  while true; do
    echo s2idle > /sys/power/mem_sleep 2>/dev/null
    sleep 30
  done
) &
