#!/bin/bash

# Argumentos: $1 = Mensaje para el usuario, $2 = Comando a ejecutar

# Añadir rutas comunes al PATH para asegurar que comandos como systemctl o shutdown funcionen
export PATH=$PATH:/usr/bin:/usr/sbin:/bin:/sbin

# Detectar y exportar display para que zenity funcione en Wayland/X11
# Prioriza variables heredadas del entorno; si no, intenta detectar desde loginctl
if [ -z "$WAYLAND_DISPLAY" ] && [ -z "$DISPLAY" ]; then
    # Obtener sesión activa del usuario real
    REAL_USER="${SUDO_USER:-${USER:-$(whoami)}}"
    USER_UID=$(id -u "$REAL_USER" 2>/dev/null || echo "${SUDO_UID:-$(id -u)}")
    XDG_RUNTIME_DIR="/run/user/$USER_UID"
    export XDG_RUNTIME_DIR

    # Buscar WAYLAND_DISPLAY en runtime dir
    if [ -d "$XDG_RUNTIME_DIR" ]; then
        WAYLAND_SOCK=$(ls "$XDG_RUNTIME_DIR"/wayland-* 2>/dev/null | head -n1)
        [ -n "$WAYLAND_SOCK" ] && export WAYLAND_DISPLAY="$(basename "$WAYLAND_SOCK")"
    fi
    # Fallback DISPLAY si no hay Wayland
    [ -z "$WAYLAND_DISPLAY" ] && export DISPLAY=":0"
fi
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export GTK_A11Y=none

# Usamos zenity para un diálogo fiable
if zenity --question --text="$1" --title="Confirmar" --width=300; then
    echo "Ejecutando: $2" >> /tmp/power_confirm.log
    eval "$2" >> /tmp/power_confirm.log 2>&1
fi
