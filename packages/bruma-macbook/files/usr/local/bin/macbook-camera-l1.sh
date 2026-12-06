#!/bin/sh
# MacBookAir7,2: recuperar C6 activando L1 en la cámara FaceTime HD.
# Generado por macbook-air-arch-setup. No cambia la política ASPM en caliente.
set -u
# La cámara se busca por su identificador (14e4:1570), no por dirección.
ADDR=
for d in /sys/bus/pci/devices/*; do
    [ "$(cat "$d/vendor" 2>/dev/null)" = 0x14e4 ] && [ "$(cat "$d/device" 2>/dev/null)" = 0x1570 ] \
        && { ADDR="${d##*/}"; break; }
done
ADDR="${ADDR:-0000:02:00.0}"
L1=/sys/bus/pci/devices/$ADDR/link/l1_aspm
log() { logger -t macbook-pcie "$*" 2>/dev/null || true; }
# Sin undervolt habilitado no hay nada que hacer: no es un fallo.
apply_uv() {
    systemctl is-enabled --quiet macbook-undervolt.service 2>/dev/null || return 0
    command -v intel-undervolt >/dev/null 2>&1 || return 0
    if intel-undervolt apply >/dev/null 2>&1; then
        log "undervolt reaplicado tras resume"
    else
        log "resume: no pude reaplicar el undervolt"
        return 1
    fi
}
# Toda salida del resume pasa por aquí: el undervolt se reaplica SIEMPRE
# (el hook 62-macbook-undervolt delega en este script).
finish() { apply_uv || { [ "$1" -eq 0 ] && exit 1; }; exit "$1"; }
wait_l1() {
    i=0
    while [ "$i" -lt 20 ]; do
        [ -e "$L1" ] && return 0
        sleep 0.25
        i=$((i + 1))
    done
    return 1
}
apply_l1() {
    wait_l1 || { log "cámara $ADDR: no aparece link/l1_aspm"; return 1; }
    echo 1 > "$L1" 2>/dev/null || { log "cámara $ADDR: el kernel rechazó L1"; return 1; }
    [ "$(cat "$L1" 2>/dev/null)" = 1 ] || { log "cámara $ADDR: L1 no quedó activo"; return 1; }
    log "cámara $ADDR: L1 activo"
}
case "${1:-boot}" in
  boot)
    [ -e "/sys/bus/pci/devices/$ADDR" ] || { log "no hay cámara FaceTime HD; nada que hacer"; exit 0; }
    apply_l1 ;;
  resume)
    # Secuencia probada para recuperar Package C6 tras S3. Recargar solo
    # facetimehd y reescribir l1_aspm no basta: remove/rescan de 02:00.0,
    # driver, L1 y retirada de Thunderbolt, estrictamente en ese orden.
    sleep 1
    if ! modprobe -r facetimehd 2>/dev/null; then
        log "resume: facetimehd ocupado; conservo la cámara y omito el ahorro"
        finish 0
    fi
    DEV=/sys/bus/pci/devices/$ADDR
    if [ ! -e "$DEV/remove" ]; then
        log "resume: la cámara $ADDR no expone remove"
        modprobe facetimehd 2>/dev/null || true
        finish 1
    fi
    echo 1 > "$DEV/remove" 2>/dev/null || {
        log "resume: no pude retirar la cámara $ADDR"
        modprobe facetimehd 2>/dev/null || true
        finish 1
    }
    sleep 2
    echo 1 > /sys/bus/pci/rescan 2>/dev/null || { log "resume: falló el rescan PCI"; finish 1; }
    wait_l1 || { log "resume: la cámara $ADDR no reapareció tras el rescan"; finish 1; }
    modprobe facetimehd 2>/dev/null || { log "resume: no pude cargar facetimehd tras el rescan"; finish 1; }
    sleep 2
    rc=0
    apply_l1 || rc=$?
    # El rescan vuelve a enumerar Thunderbolt. Este coordinador es el único que
    # lo retira tras resume cuando pcie-camera-l1 está activo.
    if systemctl is-enabled --quiet macbook-thunderbolt-off.service 2>/dev/null        && [ -x /usr/local/bin/macbook-thunderbolt-off.sh ]; then
        /usr/local/bin/macbook-thunderbolt-off.sh || { log "resume: no pude retirar Thunderbolt"; rc=1; }
    fi
    finish "$rc"
    ;;
  *) echo "uso: $0 boot|resume" >&2; exit 2 ;;
esac
