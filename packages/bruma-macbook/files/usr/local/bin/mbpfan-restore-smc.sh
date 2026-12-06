#!/bin/sh
# Hands fan control back to the SMC when mbpfan stops or fails.
# Without this, if mbpfan dies while the machine is hot the fan stays at
# the last speed written and the SMC does not take over again.
#
# Classic applesmc interface (the one mbpfan uses): fan1_manual=0 is the
# automatic mode of the firmware.
if [ -e /sys/devices/platform/applesmc.768/fan1_manual ]; then
    for f in /sys/devices/platform/applesmc.768/fan*_manual; do
        [ -w "$f" ] || continue
        echo 0 > "$f" 2>/dev/null || true
    done
    exit 0
fi
# hwmon interface: pwm1_enable=2 is the automatic mode of the firmware.
# Only the applesmc hwmon: fans of other devices are left alone.
for h in /sys/class/hwmon/hwmon*; do
    [ "$(cat "$h/name" 2>/dev/null)" = applesmc ] || continue
    for f in "$h"/pwm*_enable; do
        [ -w "$f" ] || continue
        echo 2 > "$f" 2>/dev/null || true
    done
done
exit 0
