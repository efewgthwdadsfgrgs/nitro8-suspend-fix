# MT6739 Deep Suspend Crash Fix (Magisk Module)

## The Problem

Maxwest Nitro 8 (and likely other MT6739-based devices) **randomly power off** while the screen is off. The boot reason shows `cold,powerkey` — a full PMIC shutdown, not a software reboot.

**Root cause:** The MTK System Power Manager (SPM) deep suspend path (`deep` in `/sys/power/mem_sleep`) crashes the PMIC on MT6739 when entering suspend-to-RAM. Additionally, the `system_suspend` HAL is broken by SELinux denials that prevent it from reading wakelock stats, leaving the suspend path in an undefined state.

## Symptoms

- Device powers off randomly while screen is off
- Boot reason reports `cold,powerkey` (full hardware shutdown)
- `system_suspend` logs tons of SELinux `avc: denied` errors reading wakeup sources
- Device works fine while screen is on

## The Fix

A Magisk module that:

1. **Switches suspend mode from `deep` to `s2idle`** — `s2idle` is a lighter sleep state that freezes CPUs without touching PMIC power rails, avoiding the crash
2. **Makes `system_suspend` domain permissive** via `magiskpolicy` — fixes SELinux denials that prevent the suspend HAL from functioning
3. **Disables Doze/DeviceIdle** — prevents aggressive idle management from triggering the broken suspend path
4. **Background watchdog** — continuously enforces `s2idle` every 30 seconds

## Installation

1. Download `nitro8-suspend-fix.zip`
2. Flash via Magisk Manager (Modules > Install from storage)
3. Reboot

## What It Does

### `post-fs-data.sh` (runs before boot)
```sh
magiskpolicy --live "permissive system_suspend"
echo s2idle > /sys/power/mem_sleep
```

### `service.sh` (runs after boot)
- Waits for `sys.boot_completed=1`
- Applies `magiskpolicy` and `s2idle` again (early boot may be too late for some sysfs nodes)
- Disables Doze, battery saver
- Starts background watchdog to enforce `s2idle` every 30 seconds

### `sepolicy.rule` (backup)
```
permissive system_suspend
allow system_suspend sysfs_batteryinfo dir read
allow system_suspend sysfs dir read
allow system_suspend sysfs_usb_nonplat dir read
allow system_suspend sysfs_rtc dir read
```

## Power Impact

- `s2idle` still saves power by halting CPUs when the screen is off
- It does NOT enter the deep PMIC states that `deep` suspend uses, so idle power draw is slightly higher than a properly working `deep` suspend
- On a device where `deep` literally crashes the hardware, this is the correct tradeoff

## Affected Devices

- Maxwest Nitro 8 (MT6739, kernel 4.14.186)
- Any other MT6739-based device with random screen-off poweroffs

## Technical Details

### Kernel Cmdline (for reference)
```
console=tty0 console=ttyMT0,921600n1 vmalloc=400M slub_debug=OFZPU
page_owner=on swiotlb=noforce cgroup.memory=nosocket,nokmem
androidboot.hardware=mt6739 maxcpus=8 dma_debug=off
bootopt=64S3,32N2,64N2 panic=10 printk.devkmsg=off initcall_debug=0
lpm.sleep_disabled=0 loglevel=0 quiet slub_debug= page_owner=off
nowatchdog nmi_watchdog=0 no_timer_check
```

### SELinux Denials (the smoking gun)
```
avc: denied { read } for comm="Binder:XXX" name="wakeupN" dev="sysfs"
  scontext=u:r:system_suspend:s0
  tcontext=u:object_r:sysfs_batteryinfo:s0
  tclass=dir permissive=0
```

The `system_suspend` HAL cannot read ANY wakeup source directory because SELinux blocks it on multiple sysfs contexts (`sysfs_batteryinfo`, `sysfs`, `sysfs_usb_nonplat`, `sysfs_rtc`). Without these stats, the HAL cannot properly manage suspend transitions.

### Why `deep` Crashes
MT6357 PMIC on MT6739 has a buggy deep sleep implementation. When the kernel tries to enter suspend-to-RAM via the MTK SPM driver, the PMIC enters an invalid state and triggers a full hardware shutdown. The `s2idle` path never touches the PMIC power rails, only CPU idle states.
