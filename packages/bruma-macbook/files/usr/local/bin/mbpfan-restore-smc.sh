#!/bin/sh
# Devuelve el control del ventilador al SMC cuando mbpfan para o falla.
# Sin esto, si mbpfan muere con el equipo caliente el ventilador se queda
# en la última velocidad escrita y el SMC no recupera el mando.
#
# Interfaz clásica de applesmc (la que usa mbpfan): fan1_manual=0 es el modo
# automático del firmware.
if [ -e /sys/devices/platform/applesmc.768/fan1_manual ]; then
    for f in /sys/devices/platform/applesmc.768/fan*_manual; do
        [ -w "$f" ] || continue
        echo 0 > "$f" 2>/dev/null || true
    done
    exit 0
fi
# Interfaz hwmon: pwm1_enable=2 es el modo automático del firmware.
# Solo el hwmon de applesmc: no se tocan ventiladores de otros dispositivos.
for h in /sys/class/hwmon/hwmon*; do
    [ "$(cat "$h/name" 2>/dev/null)" = applesmc ] || continue
    for f in "$h"/pwm*_enable; do
        [ -w "$f" ] || continue
        echo 2 > "$f" 2>/dev/null || true
    done
done
exit 0
