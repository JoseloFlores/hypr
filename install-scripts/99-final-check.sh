#!/bin/bash
# 99-final-check.sh — Verificación post-instalación (equivalente a 03-Final-Check.sh)
# No instala nada, solo reporta. Siempre exit 0 salvo error grave de uso.
set -u
set -o pipefail
source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"
common_init "99-final-check" || true

echo ""
echo "--- FINAL CHECK ---"
echo "Sistema: Debian ${OS_CODENAME:-?} | Usuario: ${REAL_USER:-?}"
missing=()
bins_missing=()

check_pkg() {
    if pkg_installed "$1"; then
        echo "[OK] $1: $(dpkg-query -W -f='${Version}' "$1" 2>/dev/null)"
    else
        echo "[FALTA] $1 no instalado"
        missing+=("$1")
    fi
}

GREETER="${GREETER:-noctalia}"
GREET_PKGS="greetd xdg-desktop-portal-hyprland"
if [ "$GREETER" = "noctalia" ]; then
    GREET_PKGS="$GREET_PKGS noctalia-greeter accountsservice"
else
    GREET_PKGS="$GREET_PKGS tuigreet"
fi
for p in noctalia hyprland $GREET_PKGS network-manager brightnessctl wl-clipboard; do
    check_pkg "$p"
done

GREET_BINS="Hyprland"
if [ "$GREETER" = "noctalia" ]; then
    GREET_BINS="$GREET_BINS noctalia-greeter-session"
else
    GREET_BINS="$GREET_BINS tuigreet"
fi
for b in $GREET_BINS noctalia hyprlock hypridle nmcli brightnessctl; do
    if command -v "$b" >/dev/null 2>&1; then
        echo "[OK] bin $b: $(command -v "$b")"
    else
        echo "[FALTA] bin $b no en PATH"
        bins_missing+=("$b")
    fi
done

# Terminal configurada en hyprland.conf (foot/alacritty/kitty/none son válidas).
_term="$(grep -m1 -E '^\$terminal[[:space:]]*=' "${USER_HOME:-$HOME}/.config/hypr/hyprland.conf" 2>/dev/null \
    | sed -E 's/^\$terminal[[:space:]]*=[[:space:]]*//')"
_term="${_term:-foot}"
if command -v "$_term" >/dev/null 2>&1; then
    echo "[OK] terminal $_term: $(command -v "$_term")"
else
    echo "[FALTA] terminal '$_term' (definida en hyprland.conf) no está en PATH"
    bins_missing+=("$_term")
fi

# Noctalia (informativo: no bloquea el GREAT!, cubre INSTALL_NOCTALIA=OFF)
if [ "${INSTALL_NOCTALIA:-ON}" = "OFF" ]; then
    echo "[INFO] Noctalia omitido por preset (INSTALL_NOCTALIA=OFF)"
else
    for b in noctalia wlogout playerctl grim slurp wf-recorder powerprofilesctl; do
        if command -v "$b" >/dev/null 2>&1; then
            echo "[OK] noctalia bin $b: $(command -v "$b")"
        else
            echo "[FALTA] noctalia bin $b no en PATH (revisa 30-base/71-noctalia)"
        fi
    done
    if sudo -u "${REAL_USER:-$USER}" env HOME="${USER_HOME:-$HOME}" noctalia config validate >/dev/null 2>&1; then
        echo "[OK] noctalia config validate"
    else
        echo "[FALTA] noctalia config inválida (revisa ~/.config/noctalia/)"
    fi
    for f in templates.toml templates/foot.ini templates/wlogout.css templates/hyprlock.conf templates/matugen-template.lua hooks/foot-apply.sh hooks/sync-lock-wallpaper.sh; do
        if [ -f "${USER_HOME:-$HOME}/.config/noctalia/$f" ]; then
            echo "[OK] noctalia/$f"
        else
            echo "[FALTA] ~/.config/noctalia/$f (re-ejecuta 70-dots)"
        fi
    done
    if [ -f "${USER_HOME:-$HOME}/.config/nvim/lua/plugins/themes.lua" ]; then
        echo "[OK] nvim themes.lua (base16 via template)"
    else
        echo "[FALTA] nvim themes.lua (re-ejecuta 70-dots o revisa INSTALL de nvim)"
    fi
    # Captura foto+video (plugin local jo/capture, backend wf-recorder)
    if [ "${NOCTALIA_PLUGINS:-ON}" = "OFF" ]; then
        echo "[INFO] plugins Noctalia omitidos por preset (NOCTALIA_PLUGINS=OFF)"
    else
        if [ -d "${USER_HOME:-$HOME}/Vídeos/Recordings" ]; then
            echo "[OK] ~/Vídeos/Recordings (destino jo/capture)"
        else
            echo "[FALTA] ~/Vídeos/Recordings (re-ejecuta 71-noctalia o capture-apply.sh)"
        fi
        if [ -f "${USER_HOME:-$HOME}/.config/hypr/capture-apply.sh" ]; then
            echo "[OK] capture-apply.sh desplegado (re-ejecutable tras login)"
        else
            echo "[FALTA] capture-apply.sh (re-ejecuta 70-dots)"
        fi
        # Estado persisted en settings.toml (vale sin instancia corriendo; `msg`
        # requiere socket Wayland que sudo no hereda).
        if grep -q 'jo/capture' "${USER_HOME:-$HOME}/.local/state/noctalia/settings.toml" 2>/dev/null; then
            echo "[OK] plugin jo/capture en settings.toml"
        else
            echo "[FALTA] plugin jo/capture no configurado (ejecuta ~/.config/hypr/capture-apply.sh)"
        fi
        if [ -d "${USER_HOME:-$HOME}/.local/share/noctalia/plugins/capture" ]; then
            echo "[OK] plugin jo/capture desplegado en local/share"
        else
            echo "[FALTA] plugin jo/capture no desplegado (ejecuta ~/.config/hypr/capture-apply.sh)"
        fi
    fi
fi

echo "Greetd: $(systemctl is-enabled greetd 2>&1 || echo 'no habilitado') (GREETER=$GREETER)"
if [ "$GREETER" = "noctalia" ]; then
    if systemctl cat greetd 2>/dev/null | grep -q "noctalia-greeter.toml"; then
        echo "[OK] greetd usa noctalia-greeter.toml"
    else
        echo "[FALTA] greetd no apunta a noctalia-greeter.toml (re-ejecuta 60-greetd)"
    fi
    if [ -f /var/lib/noctalia-greeter/greeter.toml ]; then
        echo "[OK] /var/lib/noctalia-greeter/greeter.toml"
    else
        echo "[FALTA] greeter.toml ausente (re-ejecuta 60-greetd)"
    fi
    if noctalia-greeter sessions 2>/dev/null | grep -qi "hyprland"; then
        echo "[OK] noctalia-greeter sessions lista Hyprland"
    else
        echo "[FALTA] sesiones Hyprland no visibles para el greeter"
    fi
    if [ -f /var/lib/noctalia-greeter/wallpaper.jpg ] || [ -f /var/lib/noctalia-greeter/wallpaper.webp ]; then
        echo "[OK] wallpaper del login sincronizado"
    else
        echo "[INFO] login sin sync aún: tras el primer login ejecuta ~/.config/hypr/greeter-sync-apply.sh"
    fi
fi
echo "auto-timezone.timer (user $REAL_USER): $(sudo -u "$REAL_USER" env HOME="$USER_HOME" systemctl --user is-enabled auto-timezone.timer 2>&1 || echo 'no habilitado/sin sesión')"

# Llavero: PAM solo auto-desbloquea el llavero `login` (misma clave que el login).
# Un `default` apuntando a otro nombre o un auth-antes-de-common-auth = prompt en Chrome.
if [ -f /etc/pam.d/greetd ]; then
    _auth_ln=$(grep -n 'pam_gnome_keyring\.so$' /etc/pam.d/greetd | head -n1 | cut -d: -f1)
    _common_ln=$(grep -n '@include common-auth' /etc/pam.d/greetd | head -n1 | cut -d: -f1)
    if grep -q 'pam_gnome_keyring\.so auto_start' /etc/pam.d/greetd && \
       [ -n "${_auth_ln:-}" ] && [ -n "${_common_ln:-}" ] && [ "$_auth_ln" -gt "$_common_ln" ]; then
        echo "[OK] greetd PAM: auth tras common-auth + session auto_start"
    else
        echo "[FALTA] greetd PAM sin orden correcto (re-ejecuta 80-pam-portals)"
    fi
else
    echo "[FALTA] /etc/pam.d/greetd no existe (re-ejecuta 60-greetd y 80-pam-portals)"
fi
if [ -f "${USER_HOME:-$HOME}/.local/share/keyrings/login.keyring" ]; then
    if [ "$(cat "${USER_HOME:-$HOME}/.local/share/keyrings/default" 2>/dev/null)" = "login" ]; then
        echo "[OK] llavero login es el predeterminado (auto-desbloqueo por PAM)"
    else
        echo "[FALTA] llavero login existe pero no es el default: echo -n login > ~/.local/share/keyrings/default"
    fi
elif ls "${USER_HOME:-$HOME}"/.local/share/keyrings/*.keyring >/dev/null 2>&1; then
    echo "[INFO] no hay login.keyring: iguala su clave a la del login en Seahorse y renómbralo a login"
fi
# Detectar si hay auto-arranque de navegador habilitado (línea sin comentar)
if grep -qE '^[[:space:]]*exec-once = \[workspace 1 silent\] \$browser' "${USER_HOME:-$HOME}/.config/hypr/hyprland.conf" 2>/dev/null; then
    echo "[INFO] Navegador auto-arranca en Hyprland: si el llavero no es login pedirá clave al entrar"
fi

if command -v hyprland >/dev/null 2>&1 || command -v Hyprland >/dev/null 2>&1; then
    echo "-> hyprland --verify-config:"
    (hyprland --verify-config 2>&1 || Hyprland --verify-config 2>&1 || true) | tail -n 5 | tee -a "$LOG"
fi

if [ ${#missing[@]} -eq 0 ] && [ ${#bins_missing[@]} -eq 0 ]; then
    echo "${OK} GREAT! Paquetes esenciales instalados." | tee -a "$LOG"
else
    echo "${WARN} Faltantes deb: ${missing[*]:-ninguno} | bins: ${bins_missing[*]:-ninguno}" | tee -a "$LOG"
    printf "%s\n" "${missing[@]}" "${bins_missing[@]}" >> "$LOG"
fi

if pkg_installed hyprland; then
    if pkg_installed noctalia; then
        echo "¡INSTALACIÓN COMPLETADA!" | tee -a "$LOG"
    else
        echo "¡INSTALACIÓN COMPLETADA CON ADVERTENCIA! Hyprland OK, falta Noctalia." | tee -a "$LOG"
        echo "Reintenta luego:" | tee -a "$LOG"
        echo "  sudo ./install.sh --only 71-noctalia,99-final-check" | tee -a "$LOG"
        echo "Sin Noctalia el sistema arranca a Hyprland (sin barra/launcher)." | tee -a "$LOG"
    fi
    if [ "${GPU_TYPE:-generic}" = "nvidia" ]; then
        echo "AVISO NVIDIA: añade 'nvidia-drm.modeset=1' a GRUB_CMDLINE_LINUX en /etc/default/grub y ejecuta: update-grub" | tee -a "$LOG"
    fi
else
    echo "¡INSTALACIÓN INCOMPLETA! Falta Hyprland. Revisa logs en $LOG_DIR" | tee -a "$LOG"
    exit 1
fi
