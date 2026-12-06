#!/bin/sh
# MacBookAir7,2: quita el LTR a la WiFi BCM4360 y a la cámara FaceTime HD
# para que el paquete llegue a C7. Generado por macbook-air-arch-setup.
# Uso: macbook-ltr-off.sh [off|on]   (on lo devuelve como estaba)
PATH=/usr/bin:/usr/sbin:/bin:/sbin
set -u
mode="${1:-off}"
case "$mode" in off) val=0:0400 ;; on) val=0400:0400 ;; *) exit 2 ;; esac
log() { logger -t macbook-pcie "$*" 2>/dev/null || true; }
hechos=
for d in /sys/bus/pci/devices/*; do
    [ "$(cat "$d/vendor" 2>/dev/null)" = 0x14e4 ] || continue
    case "$(cat "$d/device" 2>/dev/null)" in
        0x43a0) n=WiFi ;;
        0x1570) n=cámara ;;
        *) continue ;;
    esac
    if setpci -s "${d##*/}" CAP_EXP+0x28.w="$val" 2>/dev/null; then
        hechos="$hechos $n"
    else
        log "LTR: no pude cambiarlo en $n (${d##*/})"
    fi
done
[ -n "$hechos" ] && log "LTR $mode:$hechos"
exit 0
