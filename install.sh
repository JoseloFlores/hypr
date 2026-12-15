#!/bin/bash
# =============================================================================
#  Hyprland & Noctalia Installer - Debian 13 (Trixie)
#  Flujo híbrido: Core en background + gum choose en foreground + apt único final
# =============================================================================
set -eo pipefail

REPO_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)
SCRIPT_DIR="$REPO_ROOT"
LOG_DIR="$REPO_ROOT/Install-Logs"
mkdir -p "$LOG_DIR"
ORCH_LOG="$LOG_DIR/00-orchestrator-$(date +%d-%H%M%S).log"
exec > >(tee -i "$REPO_ROOT/install.log" | tee -a "$ORCH_LOG") 2>&1

echo "=== Hyprland Installer (híbrido) — Debian 13 Trixie — $(date) ==="

# --- Args ---
PRESET_FILE=""
ONLY_LIST=""
SKIP_LIST=""
DRY_RUN="0"
CHECK_ONLY=0
UNATTENDED=0

usage() {
    cat <<'EOF'
Uso:
  sudo ./install.sh [--preset FILE] [--only a,b] [--skip c] [--dry-run] [--check] [--unattended|-y]

Módulos core: 10-repos 20-drivers 30-base 40-hypr 50-fonts 60-greetd 70-dots 71-noctalia 80-pam-portals 90-services
Módulos tail: 95-grub 99-final-check

Ejemplos:
  sudo ./install.sh                          # interactivo con menús gum
  sudo ./install.sh --unattended             # sin menús, defaults predefinidos
  sudo ./install.sh -y --preset preset.example.sh
  ./install.sh --dry-run --only 70-dots
  ./install.sh --check
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --preset) PRESET_FILE="${2:-}"; shift 2;;
        --only) ONLY_LIST="${2:-}"; shift 2;;
        --skip) SKIP_LIST="${2:-}"; shift 2;;
        --dry-run) DRY_RUN="1"; shift;;
        --check) CHECK_ONLY=1; shift;;
        --unattended|-y) UNATTENDED=1; shift;;
        -h|--help) usage; exit 0;;
        *) echo "Arg desconocido: $1" >&2; usage; exit 2;;
    esac
done

# --- Auto-detectar modo no interactivo ---
if [[ ! -t 0 ]]; then
    UNATTENDED=1
fi

# --- Preset defaults (todo ON = comportamiento original) ---
REPOS="ON"; DRIVERS="ON"; BASE="ON"; HYPR="ON"; FONTS="ON"; GREETD="ON"
GREETER="noctalia"
DOTS="ON"; NOCTALIA="ON"; PAM="ON"; SERVICES="ON"; GRUB="ON"
NVIDIA_MODE="auto"
INSTALL_THUNAR="ON"; INSTALL_MEDIA="ON"; INSTALL_INPUT_GROUP="ON"
INSTALL_GRUB_THEME="ON"
INSTALL_FIREFOX="ON"; INSTALL_THUNDERBIRD="OFF"
WALLPAPER_URL=""; WALLPAPER_DIR=""

if [ -n "$PRESET_FILE" ]; then
    [ -f "$PRESET_FILE" ] || { echo "ERROR: preset no encontrado: $PRESET_FILE" >&2; exit 1; }
    # shellcheck disable=SC1090
    source "$PRESET_FILE"
    echo "-> Preset cargado: $PRESET_FILE"
fi

# Opcionales (nuevos - defaults para --unattended; respetan presets INSTALL_THUNAR, INSTALL_FIREFOX, INSTALL_MEDIA)
TERM_CHOICE="foot"
# FM_CHOICE: respeta INSTALL_THUNAR preset
if [ "${INSTALL_THUNAR:-ON}" = "OFF" ]; then FM_CHOICE="none"; else FM_CHOICE="thunar"; fi
# BROWSER_CHOICE: respeta INSTALL_FIREFOX preset (solo firefox-esr o chromium disponibles en APT)
if [ "${INSTALL_FIREFOX:-ON}" = "OFF" ]; then BROWSER_CHOICE="none"; else BROWSER_CHOICE="firefox-esr"; fi
DEV_CHOICES=("neovim")
HW_CHOICES=()

# --- Validación OS temprana (antes de cualquier fork) ---
# shellcheck disable=SC1091
source /etc/os-release 2>/dev/null || true
OS_CODENAME="${VERSION_CODENAME:-}"
if [ -z "$OS_CODENAME" ]; then
    OS_CODENAME=$(grep -oE 'trixie' <<< "${VERSION:-}" | head -n1 || true)
fi
[ -z "$OS_CODENAME" ] && OS_CODENAME="trixie"

if [ "${ID:-}" != "debian" ] || [ "$OS_CODENAME" != "trixie" ]; then
    echo "ERROR: Este instalador es solo para Debian 13 (trixie). Detectado: ${ID:-?} ${OS_CODENAME:-?}" >&2
    exit 1
fi

# --- Definición de módulos por categoría ---
ALL_CORE_MODULES=(10-repos 20-drivers 30-base 40-hypr 50-fonts 60-greetd 70-dots 71-noctalia 80-pam-portals 90-services)
ALL_TAIL_MODULES=(95-grub 99-final-check)
ALL_MODULES=("${ALL_CORE_MODULES[@]}" "${ALL_TAIL_MODULES[@]}")

# Preset OFF => skip implícito
declare -a PRESET_SKIPS=()
[ "$REPOS" = "OFF" ] && PRESET_SKIPS+=(10-repos)
[ "$DRIVERS" = "OFF" ] && PRESET_SKIPS+=(20-drivers)
[ "$BASE" = "OFF" ] && PRESET_SKIPS+=(30-base)
[ "$HYPR" = "OFF" ] && PRESET_SKIPS+=(40-hypr)
[ "$FONTS" = "OFF" ] && PRESET_SKIPS+=(50-fonts)
[ "$GREETD" = "OFF" ] && PRESET_SKIPS+=(60-greetd)
[ "$DOTS" = "OFF" ] && PRESET_SKIPS+=(70-dots)
[ "$NOCTALIA" = "OFF" ] && PRESET_SKIPS+=(71-noctalia)
[ "$PAM" = "OFF" ] && PRESET_SKIPS+=(80-pam-portals)
[ "$SERVICES" = "OFF" ] && PRESET_SKIPS+=(90-services)
[ "$GRUB" = "OFF" ] && PRESET_SKIPS+=(95-grub)

MODULES=()
if [[ -n "$ONLY_LIST" ]]; then
    IFS=',' read -r -a MODULES <<< "$ONLY_LIST"
else
    MODULES=("${ALL_MODULES[@]}")
fi

_combined_skip="$(IFS=,; echo "${PRESET_SKIPS[*]}${PRESET_SKIPS:+${SKIP_LIST:+,}}$SKIP_LIST")"
if [[ -n "$_combined_skip" ]]; then
    IFS=',' read -r -a _SK <<< "$_combined_skip"
    FILTERED=()
    for m in "${MODULES[@]}"; do
        skip_it=0
        for s in "${_SK[@]}"; do [[ "$m" == "$s" ]] && skip_it=1; done
        [[ $skip_it -eq 0 ]] && FILTERED+=("$m")
    done
    MODULES=("${FILTERED[@]}")
fi

# Determinar si es instalación "completa" (para activar fase opcionales)
# Heurística: si --only no se usó Y hay al menos 6 módulos core habilitados (tras aplicar skips)
FULL_INSTALL=0
if [[ -z "$ONLY_LIST" ]]; then
    core_count=0
    for m in "${MODULES[@]}"; do
        for cm in "${ALL_CORE_MODULES[@]}"; do [[ "$m" == "$cm" ]] && core_count=$((core_count + 1)); done
    done
    if [ "$core_count" -ge 6 ]; then
        FULL_INSTALL=1
    fi
fi

# Derivar CORE_MODULES y TAIL_MODULES de MODULES filtrados (respetan --only/--skip)
CORE_MODULES=()
TAIL_MODULES=()
for m in "${MODULES[@]}"; do
    for cm in "${ALL_CORE_MODULES[@]}"; do [[ "$m" == "$cm" ]] && CORE_MODULES+=("$m"); done
    for tm in "${ALL_TAIL_MODULES[@]}"; do [[ "$m" == "$tm" ]] && TAIL_MODULES+=("$m"); done
done

if [[ $CHECK_ONLY -eq 1 ]]; then
    printf "%-18s %s\n" "MODULO" "SCRIPT"
    for m in "${MODULES[@]}"; do printf "%-18s %s\n" "$m" "$REPO_ROOT/install-scripts/$m.sh"; done
    exit 0
fi

# --- Root check (salvo dry-run) ---
if [ "$EUID" -ne 0 ] && [ "$DRY_RUN" != "1" ]; then
    echo "ERROR: Ejecuta con sudo: sudo ./install.sh" >&2
    exit 1
fi

# --- Detección usuario/GPU (exportada a módulos) ---
# Robusta: prioriza SUDO_USER/DOAS_USER, luego logname, luego getent passwd por UID del sudoer
if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
    REAL_USER="$SUDO_USER"
elif [ -n "${DOAS_USER:-}" ] && [ "$DOAS_USER" != "root" ]; then
    REAL_USER="$DOAS_USER"
elif logname &>/dev/null; then
    REAL_USER="$(logname)"
elif [ -n "${SUDO_UID:-}" ]; then
    REAL_USER="$(getent passwd "$SUDO_UID" | cut -d: -f1)"
else
    REAL_USER="${USER:-$(whoami)}"
    [ "$REAL_USER" = "root" ] && REAL_USER="$(getent passwd 1000 | cut -d: -f1 || echo "${SUDO_USER:-user}")"
fi
USER_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
[ -z "$USER_HOME" ] || [ ! -d "$USER_HOME" ] && USER_HOME="$(eval echo ~"$REAL_USER")"
# Validación final: si todo falla, no continuar
if [ "$REAL_USER" = "root" ] || [ -z "$USER_HOME" ] || [ ! -d "$USER_HOME" ]; then
    echo "ERROR: No se pudo determinar usuario real (REAL_USER=$REAL_USER, USER_HOME=$USER_HOME)" >&2
    echo "Ejecute con sudo desde su usuario, no como root directo." >&2
    exit 1
fi

GPU_TYPE="generic"
if lspci 2>/dev/null | grep -iq "nvidia"; then GPU_TYPE="nvidia";
elif lspci 2>/dev/null | grep -iq "amd.*\(vga\|display\|graphics\)\|Advanced Micro Devices"; then GPU_TYPE="amd";
elif lspci 2>/dev/null | grep -iq "intel.*\(graphics\|display\|vga\)"; then GPU_TYPE="intel"; fi
if [ "$NVIDIA_MODE" = "OFF" ] && [ "$GPU_TYPE" = "nvidia" ]; then GPU_TYPE="generic"; fi

if [ -z "${WALLPAPER_DIR:-}" ] || [[ "${WALLPAPER_DIR:-}" == /root/* ]]; then
    WALLPAPER_DIR="$USER_HOME/Imágenes/wallpapers/wallpaper"
fi

# 71-noctalia/99-final-check leen INSTALL_NOCTALIA; el orquestador usa NOCTALIA
# para el skip de módulo. Derivar uno del otro para que preset.minimal funcione.
INSTALL_NOCTALIA="${INSTALL_NOCTALIA:-$NOCTALIA}"

export REPO_ROOT SCRIPT_DIR LOG_DIR DRY_RUN OS_CODENAME REAL_USER USER_HOME GPU_TYPE
export NVIDIA_MODE INSTALL_THUNAR INSTALL_MEDIA INSTALL_INPUT_GROUP INSTALL_GRUB_THEME
export INSTALL_FIREFOX INSTALL_THUNDERBIRD WALLPAPER_URL WALLPAPER_DIR GREETER
# Opciones que los módulos leen en subprocesos (si no se exportan, el preset se ignora)
export NOCTALIA INSTALL_NOCTALIA NOCTALIA_PLUGINS NOCTALIA_BAR_MONITOR PLUGIN_PATCH
export RESET_NETWORK INSTALL_ZSH_EXTRA FORCE_DOTS FORCE_FONTS
# Nuevos exports para opcionales
export TERM_CHOICE FM_CHOICE BROWSER_CHOICE
export DEV_CHOICES HW_CHOICES
export UNATTENDED
# LOG para Global_functions (apt_install_eatmydata lo usa)
LOG="$LOG_DIR/00-install-optionals-$(date +%d-%H%M%S).log"
export LOG

echo "-> Sistema: Debian $OS_CODENAME | Usuario: $REAL_USER | GPU: $GPU_TYPE | DRY_RUN=$DRY_RUN | UNATTENDED=$UNATTENDED"
echo "-> Módulos core: ${CORE_MODULES[*]}"
echo "-> Módulos tail: ${TAIL_MODULES[*]}"
if ! ping -c1 -W3 deb.debian.org &>/dev/null; then
    echo "ADVERTENCIA: Sin conectividad a deb.debian.org — intentando continuar..."
fi

# =============================================================================
# FUNCIONES AUXILIARES
# =============================================================================

# Cargar funciones globales (para apt_install_eatmydata, etc.)
# shellcheck disable=SC1091
source "$REPO_ROOT/install-scripts/Global_functions.sh"

CORE_LOG="/tmp/hypr-install-core-$(date +%s).log"
CORE_PID=0

# Mantener sudo vivo
sudo_keepalive() {
    while true; do
        sudo -v
        sleep 60
    done
}

# Instalar gum y eatmydata si faltan (solo modo interactivo)
bootstrap_tools() {
    if [ "$UNATTENDED" = "1" ] || [ "$DRY_RUN" = "1" ]; then
        return 0
    fi
    local need_gum=0 need_eatmydata=0
    command -v gum >/dev/null 2>&1 || need_gum=1
    command -v eatmydata >/dev/null 2>&1 || need_eatmydata=1
    if [ "$need_gum" -eq 1 ] || [ "$need_eatmydata" -eq 1 ]; then
        echo "-> Instalando herramientas TUI (gum, eatmydata)..."
        apt-get update -qq
        [ "$need_gum" -eq 1 ] && apt-get install -y -qq gum
        [ "$need_eatmydata" -eq 1 ] && apt-get install -y -qq eatmydata
    fi
}

# Ejecutar un módulo individual (igual que antes)
execute_script() {
    local mod="$1"
    local script="$REPO_ROOT/install-scripts/$mod.sh"
    if [ ! -f "$script" ]; then
        echo "ERROR: falta módulo $script" >&2
        return 1
    fi
    chmod +x "$script" || true
    echo ""
    echo "===== [$mod] ====="
    bash "$script"
}

# Core en background: ejecuta todos los módulos core en orden
run_core() {
    local failed=0
    NONBLOCKING=("71-noctalia" "99-final-check")
    for mod in "${CORE_MODULES[@]}"; do
        # Saltar si no está en MODULES (por --only/--skip)
        local run_it=0
        for m in "${MODULES[@]}"; do [[ "$m" == "$mod" ]] && run_it=1; done
        [ "$run_it" -eq 0 ] && continue

        if ! execute_script "$mod"; then
            echo "ERROR en módulo core $mod" >&2
            _nb=0
            for _n in "${NONBLOCKING[@]}"; do [[ "$mod" == "$_n" ]] && _nb=1; done
            if [ "$_nb" -eq 1 ]; then
                echo "AVISO: $mod falló pero es no-bloqueante, se continúa..." >&2
                continue
            fi
            failed=1
            break
        fi
    done
    return $failed
}

# Menús gum para opcionales
choose_optionals() {
    if [ "$UNATTENDED" = "1" ]; then
        echo "-> Modo desatendido: usando defaults predefinidos"
        return 0
    fi

    echo ""
    echo "=== Personalización opcional (gum) ==="

    # Terminal
    TERM_CHOICE=$(gum choose --header "Emulador de terminal:" \
        "foot" "alacritty" "kitty" "none" --selected "$TERM_CHOICE" --height 6) || TERM_CHOICE="foot"
    export TERM_CHOICE

    # File manager (respeta preset INSTALL_THUNAR)
    FM_CHOICE=$(gum choose --header "Gestor de archivos:" \
        "thunar" "nemo" "nautilus" "none" --selected "$FM_CHOICE" --height 6) || FM_CHOICE="thunar"
    export FM_CHOICE

    # Browser (respeta preset INSTALL_FIREFOX; solo opciones disponibles en APT Debian)
    BROWSER_CHOICE=$(gum choose --header "Navegador web:" \
        "firefox-esr" "chromium" "none" --selected "$BROWSER_CHOICE" --height 5) || BROWSER_CHOICE="firefox-esr"
    export BROWSER_CHOICE

    # Dev tools (multi-select)
    echo "-> Herramientas de desarrollo (multi-select, espacio para marcar, Enter para confirmar):"
    local dev_opts=("neovim" "vscode" "docker" "flatpak" "none")
    local dev_selected=$(gum choose --no-limit --header "Dev tools:" --selected "neovim" "${dev_opts[@]}" --height 7) || dev_selected="neovim"
    # gum choose --no-limit outputs newline-separated
    DEV_CHOICES=()
    while IFS= read -r line; do
        [ -n "$line" ] && [ "$line" != "none" ] && DEV_CHOICES+=("$line")
    done <<< "$dev_selected"
    [ ${#DEV_CHOICES[@]} -eq 0 ] && DEV_CHOICES=("neovim")
    export DEV_CHOICES

    # Hardware extra (multi-select)
    echo "-> Soporte hardware extra (espacio para marcar, Enter para confirmar):"
    local hw_opts=("fprintd" "tlp" "none")
    local hw_selected=$(gum choose --no-limit --header "Hardware extra:" "${hw_opts[@]}" --height 6) || hw_selected="none"
    HW_CHOICES=()
    while IFS= read -r line; do
        [ -n "$line" ] && [ "$line" != "none" ] && HW_CHOICES+=("$line")
    done <<< "$hw_selected"
    export HW_CHOICES

    echo "-> Selecciones: term=$TERM_CHOICE fm=$FM_CHOICE browser=$BROWSER_CHOICE dev=${DEV_CHOICES[*]} hw=${HW_CHOICES[*]}"
}

# Instalar opcionales en un solo apt-get con eatmydata
install_optionals() {
    local pkgs=()

    # Terminal
    case "$TERM_CHOICE" in
        foot) pkgs+=(foot) ;;
        alacritty) pkgs+=(alacritty) ;;
        kitty) pkgs+=(kitty) ;;
    esac

    # File manager
    case "$FM_CHOICE" in
        thunar) pkgs+=(thunar thunar-archive-plugin thunar-volman xarchiver tumbler ffmpegthumbnailer) ;;
        nemo) pkgs+=(nemo) ;;
        nautilus) pkgs+=(nautilus) ;;
    esac

    # Browser
    case "$BROWSER_CHOICE" in
        firefox-esr) pkgs+=(firefox-esr) ;;
        chromium) pkgs+=(chromium) ;;
    esac

    # Dev tools
    for dev in "${DEV_CHOICES[@]}"; do
        case "$dev" in
            neovim) pkgs+=(neovim) ;;
            vscode) pkgs+=(flatpak) ;;  # se instala via flatpak después
            docker) pkgs+=(docker.io docker-compose) ;;
            flatpak) pkgs+=(flatpak) ;;
        esac
    done

    # Hardware
    for hw in "${HW_CHOICES[@]}"; do
        case "$hw" in
            fprintd) pkgs+=(fprintd libpam-fprintd) ;;
            tlp) pkgs+=(tlp tlp-rdw) ;;
        esac
    done

    # Dedupe
    local unique_pkgs=()
    for p in "${pkgs[@]}"; do
        [[ " ${unique_pkgs[*]} " != *" $p "* ]] && unique_pkgs+=("$p")
    done

    if [ ${#unique_pkgs[@]} -eq 0 ]; then
        echo "-> No hay paquetes opcionales para instalar"
        return 0
    fi

    # Nautilus de trixie arrastra libgnome-desktop -> libxkbregistry0 1.7.0,
    # que no puede convivir con el libxkbcommon de backports que instala Hyprland.
    # Adelantar el registry de backports evita el conflicto de dependencias.
    if [ "$FM_CHOICE" = "nautilus" ]; then
        echo "-> Asegurando libxkbregistry0 de trixie-backports (compatibilidad nautilus)..."
        apt_hypr_stack libxkbregistry0 || log_warn "No se pudo asegurar libxkbregistry0 de backports; nautilus podría fallar"
    fi

    echo "-> Instalando opcionales (${#unique_pkgs[@]} paquetes): ${unique_pkgs[*]}"
    if [ "$DRY_RUN" = "1" ]; then
        echo "[DRY-RUN] apt_install_eatmydata ${unique_pkgs[*]}" | tee -a "$LOG"
        return 0
    fi

    if ! apt_install_eatmydata "${unique_pkgs[@]}"; then
        log_warn "Falló la instalación de opcionales: ${unique_pkgs[*]}"
        return 1
    fi

    # Post-install: flatpak apps (vscode)
    for dev in "${DEV_CHOICES[@]}"; do
        if [ "$dev" = "vscode" ] && command -v flatpak >/dev/null 2>&1; then
            echo "-> Instalando VS Code via flatpak..."
            sudo -u "$REAL_USER" env HOME="$USER_HOME" flatpak install -y flathub com.visualstudio.code || true
        fi
    done

    # Ajustar hyprland.conf según terminal elegida
    local hypr_conf="$USER_HOME/.config/hypr/hyprland.conf"
    if [ -f "$hypr_conf" ]; then
        case "$TERM_CHOICE" in
            foot) sudo -u "$REAL_USER" env HOME="$USER_HOME" sed -i 's/\$terminal = .*/$terminal = foot/' "$hypr_conf" ;;
            alacritty) sudo -u "$REAL_USER" env HOME="$USER_HOME" sed -i 's/\$terminal = .*/$terminal = alacritty/' "$hypr_conf" ;;
            kitty) sudo -u "$REAL_USER" env HOME="$USER_HOME" sed -i 's/\$terminal = .*/$terminal = kitty/' "$hypr_conf" ;;
        esac
        # Ajustar gestor de archivos en hyprland.conf
        case "$FM_CHOICE" in
            thunar) sudo -u "$REAL_USER" env HOME="$USER_HOME" sed -i 's/\$fileManager = .*/$fileManager = thunar/' "$hypr_conf" ;;
            nemo) sudo -u "$REAL_USER" env HOME="$USER_HOME" sed -i 's/\$fileManager = .*/$fileManager = nemo/' "$hypr_conf" ;;
            nautilus) sudo -u "$REAL_USER" env HOME="$USER_HOME" sed -i 's/\$fileManager = .*/$fileManager = nautilus/' "$hypr_conf" ;;
        esac
        # Ajustar navegador en hyprland.conf
        case "$BROWSER_CHOICE" in
            firefox-esr) sudo -u "$REAL_USER" env HOME="$USER_HOME" sed -i 's/\$browser = .*/$browser = firefox/' "$hypr_conf" ;;
            chromium) sudo -u "$REAL_USER" env HOME="$USER_HOME" sed -i 's/\$browser = .*/$browser = chromium/' "$hypr_conf" ;;
        esac
    fi

    # Activar tlp si se eligió
    if [[ " ${HW_CHOICES[*]} " == *" tlp "* ]]; then
        systemctl enable tlp 2>/dev/null || true
        systemctl start tlp 2>/dev/null || true
    fi

    # fprintd enrollment hint
    if [[ " ${HW_CHOICES[*]} " == *" fprintd "* ]]; then
        echo "NOTA: Para registrar huella ejecuta: fprintd-enroll $REAL_USER"
    fi
}

# =============================================================================
# MAIN FLOW
# =============================================================================

# 1. Bootstrap (síncrono)
bootstrap_tools

# 2. Iniciar sudo keepalive en background
if [ "$DRY_RUN" != "1" ] && [ "$UNATTENDED" = "1" ]; then
    # En desatendido también mantenemos token vivo
    sudo_keepalive &
    KEEPALIVE_PID=$!
    trap 'kill $KEEPALIVE_PID 2>/dev/null || true' EXIT
elif [ "$DRY_RUN" != "1" ]; then
    sudo_keepalive &
    KEEPALIVE_PID=$!
    trap 'kill $KEEPALIVE_PID 2>/dev/null || true' EXIT
fi

# 3. Lanzar CORE en background
echo ""
echo "=== Iniciando instalación core (background) ==="
run_core >"$CORE_LOG" 2>&1 &
CORE_PID=$!
echo "-> Core PID: $CORE_PID (log: $CORE_LOG)"
echo "-> El core sigue en background; puedes ver su progreso con: tail -f $CORE_LOG"

# 4. Menús gum en foreground (mientras core corre)
choose_optionals

# 5. Esperar core con spinner
echo ""
echo "=== Esperando finalización del core ==="
if [ "$UNATTENDED" = "1" ] || [ "$DRY_RUN" = "1" ] || ! command -v gum >/dev/null || [ ! -t 1 ]; then
    CORE_EXIT=0
    wait "$CORE_PID" || CORE_EXIT=$?
else
    # gum spin no puede ejecutar el builtin `wait`: esperamos con un wrapper
    gum spin --spinner dot --title "Instalando base del sistema..." -- \
        bash -c 'while kill -0 "$1" 2>/dev/null; do sleep 1; done' _ "$CORE_PID" || true
    CORE_EXIT=0
    wait "$CORE_PID" || CORE_EXIT=$?
fi

if [ $CORE_EXIT -ne 0 ]; then
    echo ""
    echo "ERROR: Falló la instalación core (exit $CORE_EXIT)" >&2
    echo "--- Log core ---"
    cat "$CORE_LOG"
    echo "--- Fin log ---"
    exit 1
fi
echo "-> Core completado OK"

# 6. Instalar opcionales (single apt-get) - solo en instalación completa
if [ "$FULL_INSTALL" -eq 1 ]; then
    echo ""
    echo "=== Instalando paquetes opcionales ==="
    # Los opcionales no deben abortar la instalación: si fallan, el usuario
    # todavía necesita que corran 95-grub y 99-final-check.
    if ! install_optionals; then
        log_warn "Falló la fase de opcionales; se continúa con los módulos finales."
    fi
else
    echo ""
    echo "-> Instalación parcial (--only): se omite fase de opcionales"
fi

# 7. Tail modules (secuencial)
echo ""
echo "=== Módulos finales (tail) ==="
for mod in "${TAIL_MODULES[@]}"; do
    run_it=0
    for m in "${MODULES[@]}"; do [[ "$m" == "$mod" ]] && run_it=1; done
    [ "$run_it" -eq 0 ] && continue

    if ! execute_script "$mod"; then
        echo "ERROR en módulo tail $mod" >&2
        if [ "$DRY_RUN" != "1" ]; then
            exit 1
        fi
    fi
done

echo ""
echo "Logs por módulo en: $LOG_DIR (y resumen en ./install.log)"
echo "Reinicia: sudo reboot"