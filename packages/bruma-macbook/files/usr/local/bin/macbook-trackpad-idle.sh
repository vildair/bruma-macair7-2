#!/bin/bash
# MacBookAir7,2: con la pantalla interna apagada desvincula bcm5974 para que
# el USB interno (05ac:0291) se suspenda; el teclado lo despierta. Al
# encenderse la pantalla lo vuelve a vincular. Generado por macbook-air-arch-setup.
set -u
INTERVAL="${MBA_TRACKPAD_INTERVAL:-2}"
log() { logger -t macbook-trackpad "$*" 2>/dev/null || true; }
find_usb() {
    local d v p
    for d in /sys/bus/usb/devices/*; do
        [ -r "$d/idVendor" ] && [ -r "$d/idProduct" ] || continue
        read -r v <"$d/idVendor"; read -r p <"$d/idProduct"
        [ "$v" = 05ac ] && [ "$p" = 0291 ] && { DEV="${d##*/}"; return 0; }
    done
    return 1
}
find_dpms() {
    local f
    for f in /sys/class/drm/card*-eDP-*/dpms; do [ -e "$f" ] && { DPMS="$f"; return 0; }; done
    return 1
}
DEV= DPMS= IFACE= CTRL=on asleep=0
sleep_pad() {
    local i
    find_usb || return 0
    IFACE=
    for i in /sys/bus/usb/devices/"$DEV":*; do
        [ "$(basename "$(readlink -f "$i/driver" 2>/dev/null)")" = bcm5974 ] && { IFACE="${i##*/}"; break; }
    done
    [ -n "$IFACE" ] || return 0
    read -r CTRL <"/sys/bus/usb/devices/$DEV/power/control" 2>/dev/null || CTRL=on
    echo "$IFACE" >/sys/bus/usb/drivers/bcm5974/unbind 2>/dev/null || { log "no pude desvincular $IFACE"; return 0; }
    echo auto >"/sys/bus/usb/devices/$DEV/power/control" 2>/dev/null || true
    asleep=1
    log "pantalla apagada: trackpad dormido ($IFACE)"
}
wake_pad() {
    [ "$asleep" -eq 1 ] || return 0
    asleep=0
    echo "$CTRL" >"/sys/bus/usb/devices/$DEV/power/control" 2>/dev/null || true
    [ -e "/sys/bus/usb/devices/$IFACE/driver" ] \
        || echo "$IFACE" >/sys/bus/usb/drivers/bcm5974/bind 2>/dev/null \
        || { log "no pude vincular $IFACE de nuevo"; return 0; }
    log "pantalla encendida: trackpad de vuelta ($IFACE)"
}
trap "wake_pad; exit 0" TERM INT HUP
find_dpms || { log "no hay pantalla eDP; nada que hacer"; exit 0; }
modprobe bcm5974 2>/dev/null || true
# Espera sin crear procesos: read con tiempo límite sobre una FIFO vacía.
FIFO="$(mktemp -u /run/macbook-trackpad-idle.XXXXXX)"
mkfifo -m 600 "$FIFO" && exec 9<>"$FIFO" && rm -f "$FIFO"
state=
while :; do
    read -r state <"$DPMS" 2>/dev/null || state=On
    if [ "$state" = Off ]; then
        [ "$asleep" -eq 1 ] || sleep_pad
    else
        wake_pad
    fi
    read -r -t "$INTERVAL" -u 9 _ 2>/dev/null || true
done
