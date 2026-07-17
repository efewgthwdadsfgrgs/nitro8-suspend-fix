#!/system/bin/sh

# Fix SELinux denials for system_suspend HAL
magiskpolicy --live "permissive system_suspend" 2>/dev/null

# Switch from deep to s2idle (avoids PMIC crash during deep suspend)
echo s2idle > /sys/power/mem_sleep 2>/dev/null
