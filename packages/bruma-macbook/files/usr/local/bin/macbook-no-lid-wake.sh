#!/bin/sh
# MacBookAir7,2: qué puede despertar el equipo de la suspensión.
# Generado por macbook-air-arch-setup.
set_wake() {
    want="$2"
    cur="$(awk -v d="$1" '$1 == d { sub(/^\*/, "", $3); print $3 }' /proc/acpi/wakeup)"
    [ -n "$cur" ] || return 0
    [ "$cur" = "$want" ] || echo "$1" > /proc/acpi/wakeup 2>/dev/null || true
}
for dev in XHC1; do set_wake "$dev" disabled; done
for dev in LID0; do set_wake "$dev" enabled; done
exit 0
