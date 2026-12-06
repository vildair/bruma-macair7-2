#!/usr/bin/env bash
# intel_pstate-profile-hook: turbo y % de frecuencia según el perfil activo de
# power-profiles-daemon. Generado por macbook-air-arch-setup.
# Valores "no_turbo max min"; se cambian en /etc/macbook-air.conf.
# Uso manual: intel_pstate-profile-hook.sh performance|balanced|power-saver
set -u
PSTATE_DIR=/sys/devices/system/cpu/intel_pstate
P_PERFORMANCE="0 100 0"
P_BALANCED="0 85 15"
P_POWERSAVER="1 70 10"

w() { if [ -w "$PSTATE_DIR/$1" ]; then echo "$2" > "$PSTATE_DIR/$1" 2>/dev/null || true; fi; }

apply_profile() {
    local v turbo max min
    case "$1" in
        performance) v="$P_PERFORMANCE" ;;
        balanced)    v="$P_BALANCED" ;;
        power-saver) v="$P_POWERSAVER" ;;
        *) echo "perfil desconocido: $1" >&2; return 1 ;;
    esac
    read -r turbo max min <<<"$v"
    # min a 0 primero: max nunca puede quedar por debajo de min.
    w min_perf_pct 0
    w max_perf_pct "$max"
    w min_perf_pct "$min"
    w no_turbo "$turbo"
    logger -t intel_pstate-hook "perfil $1: no_turbo=$turbo max=$max min=$min" 2>/dev/null || true
}

current_profile() { timeout 2 powerprofilesctl get 2>/dev/null || true; }

if [ $# -eq 1 ]; then
    apply_profile "$1"
    exit $?
fi

# El servicio no depende de power-profiles-daemon en systemd (así no puede
# quedar fuera del arranque por un conflicto de orden): espera aquí a que
# responda, hasta 60 s. Si no llega, sigue en modo sondeo.
p=""
i=0
while [ "$i" -lt 60 ]; do
    p="$(current_profile)"
    [ -n "$p" ] && break
    sleep 1
    i=$((i + 1))
done
if [ -n "$p" ]; then
    apply_profile "$p"
else
    logger -t intel_pstate-hook "power-profiles-daemon no responde tras 60 s; sigo por sondeo" 2>/dev/null || true
fi

# Nombre del bus: se elige con el daemon ya en marcha.
BUS=org.freedesktop.UPower.PowerProfiles
OBJ=/org/freedesktop/UPower/PowerProfiles
if ! timeout 2 gdbus introspect --system -d "$BUS" -o "$OBJ" >/dev/null 2>&1; then
    BUS=net.hadess.PowerProfiles
    OBJ=/net/hadess/PowerProfiles
fi

if command -v gdbus >/dev/null 2>&1; then
    gdbus monitor --system -d "$BUS" -o "$OBJ" 2>/dev/null | while IFS= read -r line; do
        case "$line" in
            *PropertiesChanged*ActiveProfile*)
                p="$(current_profile)"
                [ -n "$p" ] && apply_profile "$p"
                ;;
        esac
    done
    logger -t intel_pstate-hook "gdbus monitor terminó; paso a sondeo cada 5 s" 2>/dev/null || true
fi

# Respaldo: sondeo. Solo escribe cuando el perfil cambia.
last="$(current_profile)"
while sleep 5; do
    p="$(current_profile)"
    if [ -n "$p" ] && [ "$p" != "$last" ]; then
        apply_profile "$p"
        last="$p"
    fi
done
