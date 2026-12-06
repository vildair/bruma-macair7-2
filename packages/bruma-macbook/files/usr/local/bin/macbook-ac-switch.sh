#!/bin/sh
# macbook-ac-switch: perfil de energía según cargador. Generado por macbook-air-arch-setup.
ON_AC="balanced"
ON_BATTERY="power-saver"
online=""
for ps in /sys/class/power_supply/*; do
    [ "$(cat "$ps/type" 2>/dev/null)" = Mains ] || continue
    online="$(cat "$ps/online" 2>/dev/null)"
    break
done
[ -n "$online" ] || exit 0
if [ "$online" = 1 ]; then want="$ON_AC"; else want="$ON_BATTERY"; fi
[ "$(timeout 2 powerprofilesctl get 2>/dev/null)" = "$want" ] && exit 0
timeout 3 powerprofilesctl set "$want" && logger -t macbook-ac-switch "cargador=$online -> $want"
