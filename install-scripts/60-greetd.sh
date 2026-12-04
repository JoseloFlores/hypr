#!/bin/bash
# 60-greetd.sh — Greetd + login gráfico (GREETER=noctalia | tuigreet)
set -eo pipefail
source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"
common_init "60-greetd"

GREETER="${GREETER:-noctalia}"
log "6/10 Configurando greetd (GREETER=$GREETER)..."

if [ "$DRY_RUN" = "1" ]; then
    echo "[DRY-RUN] greetd GREETER=$GREETER + usermod video/render/input + override Restart=always" | tee -a "$LOG"
    exit 0
fi

# Fallback texto siempre disponible (si noctalia-greeter falla o se
# desinstala, su drop-in en /usr/lib deja de existir y greetd vuelve aquí).
mkdir -p /etc/greetd
mkdir -p /var/cache/tuigreet
chown -R _greetd: /var/cache/tuigreet || true
chmod 0755 /var/cache/tuigreet || true

cat > /etc/greetd/config.toml <<'EOF'
[terminal]
vt = 1
[default_session]
# Fallback texto (Hyprland capital H = binario/sesión wayland de Debian).
command = "/usr/bin/tuigreet --time --remember --remember-session --asterisks --sessions /usr/share/wayland-sessions --cmd Hyprland"
user = "_greetd"
EOF
cp -a /etc/greetd/config.toml /etc/greetd/config.toml.bak-tuigreet 2>/dev/null || true

if [ "$GREETER" = "noctalia" ]; then
    # Login gráfico Noctalia: usa /etc/greetd/noctalia-greeter.toml (vt=7)
    # vía drop-in del paquete (/usr/lib/.../greetd.service.d/noctalia-greeter.conf).
    if apt_install_resilient noctalia-greeter accountsservice; then
        log "-> noctalia-greeter instalado (usa noctalia-greeter.toml)"
    else
        log_warn "noctalia-greeter no instalable, se mantiene tuigreet en config.toml"
        log_warn "Reintento manual (fija versiones de backports):"
        log_warn "  sudo apt install -y noctalia-greeter accountsservice libdrm-common=2.4.134-3~bpo13+1 libdrm2=2.4.134-3~bpo13+1 libdrm-amdgpu1=2.4.134-3~bpo13+1 libdrm-intel1=2.4.134-3~bpo13+1 libwayland-client0=1.25.0-2~bpo13+1 libwayland-server0=1.25.0-2~bpo13+1 libwayland-egl1=1.25.0-2~bpo13+1"
    fi

    # Defaults del login: usuario + sesión Hyprland + teclado español.
    # El Sync de Noctalia (sync.toml) y la UI nunca tocan este archivo.
    # Usamos ruta absoluta porque el binario acaba de instalarse y 'command -v' puede no verlo.
    if [ -x /usr/bin/noctalia-greeter ] || command -v noctalia-greeter >/dev/null 2>&1; then
        mkdir -p /var/lib/noctalia-greeter
        cat > /var/lib/noctalia-greeter/greeter.toml <<EOF
[session]
default = "Hyprland"

[user]
default = "$REAL_USER"

[appearance]
scheme = "Noctalia"

[keyboard]
layout = "es"
EOF
        chown _greetd:_greetd /var/lib/noctalia-greeter/greeter.toml
        chmod 644 /var/lib/noctalia-greeter/greeter.toml
        log "-> greeter.toml (usuario $REAL_USER, sesión Hyprland, teclado es)"
        # Sync sin contraseña para el usuario (el primer Sync se hace
        # tras el primer login: Settings → Security → Noctalia Greeter).
        /usr/bin/noctalia-greeter passwordless-sync enable "$REAL_USER" 2>/dev/null \
            && log "-> passwordless-sync para $REAL_USER" \
            || log_warn "passwordless-sync pendiente (ejecuta tras instalar: sudo noctalia-greeter passwordless-sync enable $REAL_USER)"
    else
        log_warn "noctalia-greeter binario no encontrado tras instalación, greeter.toml no creado"
    fi
else
    log "-> GREETER=tuigreet: solo pantalla texto (config.toml)"
fi

usermod -aG video,render,input _greetd || true
usermod -aG video,render,input,audio "$REAL_USER" || true
# Grupo input opcional — como InputGroup.sh de Debian-Hyprland
if [ "${INSTALL_INPUT_GROUP:-ON}" != "OFF" ]; then
    usermod -aG input "$REAL_USER" || true
fi

mkdir -p /etc/systemd/system/greetd.service.d/
cat > /etc/systemd/system/greetd.service.d/override.conf <<EOF
[Service]
Restart=always
RestartSec=5
EOF
systemctl daemon-reload
log_ok "Greetd OK (GREETER=$GREETER)"
