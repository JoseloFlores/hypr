#!/bin/bash
# 30-base.sh — Paquetes base + backlight + locales (paso 3/10 original)
set -eo pipefail
source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"
common_init "30-base"

log "3/10 Instalando herramientas base..."

BASE_PKGS=(
    wget curl bc jq python3 fontconfig libnotify-bin dbus-user-session xdg-utils
    build-essential pkg-config unzip
    network-manager network-manager-applet nm-connection-editor iw rfkill
    gvfs gvfs-backends gvfs-fuse gvfs-daemons udisks2 udiskie
    pipewire pipewire-alsa pipewire-audio pipewire-pulse wireplumber pavucontrol
    alsa-utils alsa-ucm-conf libspa-0.2-bluetooth
    bluez blueman
    wl-clipboard cliphist brightnessctl playerctl
    grim slurp swappy wf-recorder wlogout
    xdg-desktop-portal xdg-desktop-portal-gtk xdg-user-dirs
    nwg-look
    vim zenity
    # mako-notifier: provee el virtual notification-daemon que blueman exige.
    # Sin proveedor explícito apt arrastra cinnamon/muffin/nemo.
    # Nunca se autostartea: Noctalia es quien sirve las notificaciones.
    mako-notifier
    fonts-jetbrains-mono fonts-noto-color-emoji fonts-firacode
    gnome-keyring libpam-gnome-keyring seahorse
    polkitd pkexec qt6-wayland libpam-systemd
)
# NOTA: Paquetes opcionales (terminal, file manager, browser, media) se instalan
# en la fase final única con eatmydata (install.sh install_optionals).
# Los presets INSTALL_FIREFOX, INSTALL_THUNAR, INSTALL_MEDIA, INSTALL_THUNDERBIRD,
# INSTALL_ZSH_EXTRA se leen en install.sh para poblar la lista de opcionales.
# Thunderbird se mantiene aquí solo si preset lo pide (es raro y no hay menú gum para él).
if [ "${INSTALL_THUNDERBIRD:-OFF}" = "ON" ]; then
    BASE_PKGS+=(thunderbird)
fi
if [ "${INSTALL_ZSH_EXTRA:-OFF}" = "ON" ]; then
    BASE_PKGS+=(zsh)
fi

apt_install_resilient "${BASE_PKGS[@]}"
apt_hypr_stack xdg-desktop-portal-hyprland || true
# hyprpolkitagent anticipado (40-hypr lo reinstala, no-op): satisface el virtual
# polkit-1-auth-agent de nm-applet y evita que apt arrastre cinnamon.
apt_hypr_stack hyprpolkitagent || true

run_cmd systemctl enable bluetooth || true

# mako-notifier: instalado solo para satisfacer virtual package notification-daemon
# (evita que blueman arrastre cinnamon). Noctalia sirve notificaciones.
# Prevenir autostart explícitamente (systemd user unit o xdg autostart).
run_cmd systemctl --global disable mako mako-notifier 2>/dev/null || true
run_cmd systemctl --global mask mako mako-notifier 2>/dev/null || true
# También deshabilitar xdg autostart si existe (insertar una sola vez, dentro
# del grupo [Desktop Entry]; NO prefijar cada línea del archivo). El paquete se
# llama mako-notifier pero el binario/escritorio puede ser mako.desktop.
for autostart in \
    /etc/xdg/autostart/mako.desktop /etc/xdg/autostart/mako-notifier.desktop \
    /usr/share/applications/mako.desktop /usr/share/applications/mako-notifier.desktop; do
    [ -f "$autostart" ] || continue
    sed -i '/^Hidden=/d; /^NoDisplay=/d' "$autostart" 2>/dev/null || true
    if grep -q '^\[Desktop Entry\]' "$autostart" 2>/dev/null; then
        sed -i '/^\[Desktop Entry\]/a Hidden=true' "$autostart" 2>/dev/null || true
        sed -i '/^\[Desktop Entry\]/a NoDisplay=true' "$autostart" 2>/dev/null || true
    fi
done

if [ "$DRY_RUN" = "1" ]; then
    echo "[DRY-RUN] udev 90-backlight.rules + locale-gen + xdg-user-dirs-update" | tee -a "$LOG"
    exit 0
fi

cat > /etc/udev/rules.d/90-backlight.rules <<'UDEV'
SUBSYSTEM=="backlight", ACTION=="add", RUN+="/bin/chgrp video /sys/class/backlight/%k/brightness", RUN+="/bin/chmod g+w /sys/class/backlight/%k/brightness"
UDEV
udevadm control --reload-rules 2>/dev/null || true
udevadm trigger --subsystem-match=backlight --action=add 2>/dev/null || true
for bl in /sys/class/backlight/*/brightness; do
    [ -e "$bl" ] || continue
    chgrp video "$bl" 2>/dev/null || true
    chmod g+w "$bl" 2>/dev/null || true
done

if command -v locale-gen >/dev/null 2>&1; then
    for loc in es_ES.UTF-8 es_AR.UTF-8; do
        if ! locale -a 2>/dev/null | grep -qi "^${loc}$\|^${loc%%.*}"; then
            sed -i -E "s/^# *${loc}/${loc}/" /etc/locale.gen 2>/dev/null || true
            grep -q "^${loc}" /etc/locale.gen 2>/dev/null || echo "${loc} UTF-8" >> /etc/locale.gen
        fi
    done
    locale-gen es_ES.UTF-8 es_AR.UTF-8 >/dev/null 2>&1 || locale-gen || true
fi

USER_LANG="$(sudo -u "$REAL_USER" bash -lc 'printf %s "${LANG:-}"' 2>/dev/null || true)"
if locale -a 2>/dev/null | grep -qi 'es_ES'; then
    XDG_LANG="es_ES.UTF-8"
elif [ -n "$USER_LANG" ]; then
    XDG_LANG="$USER_LANG"
else
    XDG_LANG="C.UTF-8"
fi
sudo -u "$REAL_USER" env HOME="$USER_HOME" LANG="$XDG_LANG" xdg-user-dirs-update --force || true
sudo -u "$REAL_USER" env HOME="$USER_HOME" bash -c 'thunar -q 2>/dev/null || true' || true
log_ok "Base OK"
