#!/bin/bash
# 10-repos.sh — Repositorios Debian (contrib non-free non-free-firmware + backports)
# Extraído 1:1 del paso 1/10 de install.sh original.
set -eo pipefail
source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"
common_init "10-repos"

log "1/10 Configurando repositorios (contrib non-free non-free-firmware)..."

if [ "$DRY_RUN" = "1" ]; then
    echo "[DRY-RUN] parchear /etc/apt/sources.list + *.sources + backports si trixie + apt-get update" | tee -a "$LOG"
    exit 0
fi

mkdir -p /etc/apt/apt.conf.d
cat > /etc/apt/apt.conf.d/99resilient <<'EOF'
Acquire::Retries "5";
Acquire::http::Timeout "20";
Acquire::https::Timeout "20";
APT::Get::Assume-Yes "true";
EOF

if [ -f /etc/apt/sources.list ]; then
    sed -i -E '/^deb(-src)?\s+http:\/\/(deb\.debian\.org|security\.debian\.org)/ {
        /contrib/! s/main/main contrib/
        /non-free-firmware/! s/main/main non-free-firmware/
        /non-free/! s/main/main non-free/
    }' /etc/apt/sources.list
fi

for src in /etc/apt/sources.list.d/*.sources; do
    [ -f "$src" ] || continue
    if grep -q "^Components:" "$src" && grep -qE "(deb\.debian\.org|security\.debian\.org)" "$src"; then
        sed -i -E 's/^Components:.*/Components: main contrib non-free non-free-firmware/' "$src" || true
    fi
done

if [ "$OS_CODENAME" = "trixie" ]; then
    cat > /etc/apt/sources.list.d/trixie-backports.list <<EOF
deb http://deb.debian.org/debian trixie-backports main contrib non-free non-free-firmware
deb-src http://deb.debian.org/debian trixie-backports main contrib non-free non-free-firmware
EOF
    log "-> Backports asegurado para Trixie"
else
    log_warn "OS '$OS_CODENAME' no soportado: este instalador es solo Debian 13 trixie."
fi

# Repo Noctalia (lo necesitan 60-greetd -> noctalia-greeter y 71-noctalia -> shell).
# 71-noctalia.sh lo reintenta de forma idempotente si aquí falla.
if [ "${GREETER:-noctalia}" = "noctalia" ] || [ "${NOCTALIA:-ON}" != "OFF" ]; then
    NOCTALIA_SUITE="noctalia-trixie"
    if ! dpkg-query -W -f='${Status}' nickh-archive-keyring 2>/dev/null | grep -q "install ok installed"; then
        log "-> keyring Noctalia..."
        run_bash "keyring noctalia" \
            bash -c 'wget -q https://pkg.noctalia.dev/deb/nickh-archive-keyring.deb -O /tmp/nickh-archive-keyring.deb && dpkg -i /tmp/nickh-archive-keyring.deb' || \
            log_warn "keyring noctalia falló (71-noctalia lo reintentará)"
    fi
    if [ ! -f "/etc/apt/sources.list.d/$NOCTALIA_SUITE.sources" ]; then
        log "-> suite Noctalia: $NOCTALIA_SUITE"
        run_bash "sources noctalia" \
            bash -c "wget -q -O /etc/apt/sources.list.d/$NOCTALIA_SUITE.sources https://pkg.noctalia.dev/deb/$NOCTALIA_SUITE.sources" || \
            log_warn "sources noctalia falló (71-noctalia lo reintentará)"
    fi
    # Pin: el repo Noctalia publica libdrm*/libwayland*/libwlroots con pin 100
    # frente a 500 de Debian y apt no resuelve las deps de noctalia-greeter.
    # Prioridad 600 solo para estos paquetes (no toca el resto del sistema).
    cat > /etc/apt/preferences.d/60-noctalia-greeter <<'EOF'
Explanation: Preferir libs del repo Noctalia para noctalia-greeter
Package: noctalia-greeter libwlroots-0.20 libdrm2 libdrm-common libdrm-amdgpu1 libdrm-intel1 libdrm-nouveau2 libdrm-radeon1 libwayland-client0 libwayland-server0 libwayland-egl1
Pin: origin pkg.noctalia.dev
Pin-Priority: 600
EOF
    log "-> Pin Noctalia OK (/etc/apt/preferences.d/60-noctalia-greeter)"
fi

apt_update_resilient
log_ok "Repos OK ($OS_CODENAME)"
