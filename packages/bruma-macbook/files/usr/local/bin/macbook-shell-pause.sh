#!/bin/bash
# MacBookAir7,2: pausa el shell (Noctalia) con la pantalla interna apagada
# para que la GPU se suspenda y el paquete llegue a PC10. Generado por
# macbook-air-arch-setup. Variables: MBA_SHELL_PROCS (por defecto noctalia),
# MBA_SHELL_PULSE (20 s) y MBA_SHELL_AWAKE (1 s).
set -u
PROCS="${MBA_SHELL_PROCS:-noctalia}"
PULSE="${MBA_SHELL_PULSE:-20}"
AWAKE="${MBA_SHELL_AWAKE:-1}"
INTERVAL=2
log() { logger -t macbook-shell-pause "$*" 2>/dev/null || true; }
DPMS=
for f in /sys/class/drm/card*-eDP-*/dpms; do [ -e "$f" ] && { DPMS="$f"; break; }; done
[ -n "$DPMS" ] || { log "no hay pantalla eDP; nada que hacer"; exit 0; }
pids() { local p; for p in $PROCS; do pgrep -x "$p"; done; }
paused=0 since=0 PIDS=
stop_shell() { PIDS="$(pids | tr "\n" " ")"; [ -n "${PIDS// }" ] || return 0; kill -STOP $PIDS 2>/dev/null || true; }
cont_shell() { [ -n "${PIDS// }" ] && kill -CONT $PIDS 2>/dev/null; return 0; }
resume_all() { [ "$paused" -eq 1 ] || return 0; cont_shell; paused=0; log "pantalla encendida: shell reanudado"; }
trap "resume_all; exit 0" TERM INT HUP
FIFO="$(mktemp -u /run/macbook-shell-pause.XXXXXX)"
mkfifo -m 600 "$FIFO" && exec 9<>"$FIFO" && rm -f "$FIFO"
wait_s() { read -r -t "$1" -u 9 _ 2>/dev/null || true; }
while :; do
    read -r state <"$DPMS" 2>/dev/null || state=On
    if [ "$state" = Off ]; then
        if [ "$paused" -eq 0 ]; then
            stop_shell; paused=1; since=$SECONDS
            log "pantalla apagada: shell en pausa (${PIDS% })"
        elif [ $((SECONDS - since)) -ge "$PULSE" ]; then
            # Pulso: deja que el shell atienda la inactividad (suspender).
            cont_shell; wait_s "$AWAKE"
            read -r state <"$DPMS" 2>/dev/null || state=On
            if [ "$state" = Off ]; then stop_shell; since=$SECONDS; else resume_all; fi
        fi
    else
        resume_all
    fi
    wait_s "$INTERVAL"
done
