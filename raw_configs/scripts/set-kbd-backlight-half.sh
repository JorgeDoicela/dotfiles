#!/bin/sh
PATH="$HOME/.nix-profile/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
export PATH

[ -d /sys/class/leds/dell::kbd_backlight ] || exit 0

LOG="$HOME/.local/state/kbd-backlight.log"
mkdir -p "$(dirname "$LOG")"

log() {
    printf '%s %s\n' "$(date -Iseconds)" "$1" >> "$LOG"
}

out=""
for i in $(seq 1 30); do
    if out=$(brightnessctl --device='dell::kbd_backlight' set 1 2>&1); then
        log "OK intento=$i brillo=1 (50%) — $out"
        exit 0
    fi
    sleep 1
done

log "ERROR: no se pudo encender el teclado tras 30 intentos ($out)"
exit 1
