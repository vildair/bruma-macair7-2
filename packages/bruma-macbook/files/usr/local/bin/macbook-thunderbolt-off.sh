#!/bin/sh
# MacBookAir7,2: retirar Thunderbolt y permitir D3hot en RP05.
# Generado por macbook-air-arch-setup.
set -u
# Thunderbolt 2 (Falcon Ridge, 8086:156b) y su puerto raíz se buscan por
# identificador; las direcciones fijas quedan de respaldo.
DEV=
for d in /sys/bus/pci/devices/*; do
    [ "$(cat "$d/vendor" 2>/dev/null)" = 0x8086 ] && [ "$(cat "$d/device" 2>/dev/null)" = 0x156b ] \
        && { DEV="$d"; break; }
done
if [ -n "$DEV" ]; then
    ROOT="$(dirname "$(readlink -f "$DEV")")"
else
    DEV=/sys/bus/pci/devices/0000:05:00.0
    ROOT=/sys/bus/pci/devices/0000:00:1c.4
fi
log() { logger -t macbook-pcie "$*" 2>/dev/null || true; }
modprobe -r thunderbolt 2>/dev/null || true
if [ -e "$DEV/remove" ]; then
    echo 1 > "$DEV/remove" 2>/dev/null || { log "Thunderbolt: no pude retirar 05:00.0"; exit 1; }
fi
if [ -e "$ROOT/power/control" ]; then
    echo auto > "$ROOT/power/control" 2>/dev/null || true
fi
log "Thunderbolt retirado; RP05 runtime PM=auto"
exit 0
