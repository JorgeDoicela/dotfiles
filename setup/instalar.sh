#!/usr/bin/env bash
# ==============================================================================
# ORQUESTADOR DE APROVISIONAMIENTO DEL SISTEMA BASE (NIVEL 1 — DEBIAN)
# ==============================================================================
# Arquitectura declarativa por capacidades:
#   - Núcleo Base Universal: siempre se despliega (Hyprland, SDDM, PipeWire,
#     TLP, SSH/UFW, earlyoom, PCManFM-Qt, GVFS/FUSE, Brave, Flatpak).
#   - Módulos Opcionales (setup/modules/*.sh): gobernados por el manifiesto
#     hosts/<hostname>/system.conf (todos en 0 por defecto para PCs ligeras)
#     y sobreescribibles mediante flags CLI (--with-<mod>, --without-<mod>, --only <mod>).

set -euo pipefail

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$CURRENT_DIR/.." && pwd)"
CURRENT_USER="${SUDO_USER:-$(logname 2>/dev/null || echo "jorge")}"
CURRENT_HOST="$(hostname)"

readonly AVAILABLE_MODULES=(steam wine kvm docker dotnet pseint antigravity netsec vpn)

# Defaults seguros (perfil ligero universal: 0 = deshabilitado)
ENABLE_STEAM=0
ENABLE_WINE=0
ENABLE_KVM=0
ENABLE_DOCKER=0
ENABLE_DOTNET=0
ENABLE_PSEINT=0
ENABLE_ANTIGRAVITY=0
ENABLE_NETSEC=0
ENABLE_VPN=0

ONLY_MODULE=""
DRY_RUN=0
declare -A CLI_OVERRIDES=()

usage() {
    cat <<EOF
Uso: sudo bash ./setup/instalar.sh [opciones]

Opciones:
  --host <nombre>          Usar el manifiesto hosts/<nombre>/system.conf en lugar de \$(hostname).
  --only <modulo>          Ejecutar únicamente un módulo opcional (${AVAILABLE_MODULES[*]}).
  --with-<modulo>          Habilitar un módulo opcional sobre el manifiesto del host.
  --without-<modulo>       Deshabilitar un módulo opcional sobre el manifiesto del host.
  --dry-run                Mostrar el plan de módulos resuelto para el host sin modificar el sistema.
  -h, --help               Mostrar esta ayuda.

Ejemplos:
  bash ./setup/instalar.sh --dry-run                   # Inspecciona qué se instalaría en este host
  sudo bash ./setup/instalar.sh                        # Aplica núcleo base + hosts/\$(hostname)/system.conf
  sudo bash ./setup/instalar.sh --with-steam           # Añade Steam al despliegue actual
  sudo bash ./setup/instalar.sh --only steam           # Instala solo el módulo de Steam
  sudo bash ./setup/instalar.sh --host jorge-terciaria # Usa el manifiesto de jorge-terciaria
EOF
}

is_valid_module() {
    local target="$1"
    local mod
    for mod in "${AVAILABLE_MODULES[@]}"; do
        if [ "$mod" = "$target" ]; then
            return 0
        fi
    done
    return 1
}

# Parseo de argumentos CLI (permitir --help sin root)
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
        --host)
            if [[ $# -lt 2 ]]; then
                echo "Error: --host requiere un nombre de host." >&2
                exit 1
            fi
            if [[ ! "$2" =~ ^[a-zA-Z0-9._-]+$ ]]; then
                echo "Error: Nombre de host inválido '$2'." >&2
                exit 1
            fi
            CURRENT_HOST="$2"
            shift 2
            ;;
        --only)
            if [[ $# -lt 2 ]]; then
                echo "Error: --only requiere un nombre de módulo." >&2
                exit 1
            fi
            if ! is_valid_module "$2"; then
                echo "Error: Módulo desconocido '$2'. Disponibles: ${AVAILABLE_MODULES[*]}" >&2
                exit 1
            fi
            ONLY_MODULE="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        --with-*)
            mod="${1#--with-}"
            if ! is_valid_module "$mod"; then
                echo "Error: Módulo desconocido '$mod'. Disponibles: ${AVAILABLE_MODULES[*]}" >&2
                exit 1
            fi
            CLI_OVERRIDES["$mod"]=1
            shift
            ;;
        --without-*)
            mod="${1#--without-}"
            if ! is_valid_module "$mod"; then
                echo "Error: Módulo desconocido '$mod'. Disponibles: ${AVAILABLE_MODULES[*]}" >&2
                exit 1
            fi
            CLI_OVERRIDES["$mod"]=0
            shift
            ;;
        *)
            echo "Error: Opción no reconocida '$1'. Usa --help para ver las opciones." >&2
            exit 1
            ;;
    esac
done

# Cargar manifiesto declarativo del host si existe
HOST_MANIFEST="$REPO_ROOT/hosts/${CURRENT_HOST}/system.conf"
if [ -f "$HOST_MANIFEST" ]; then
    MANIFEST_STATUS="hosts/${CURRENT_HOST}/system.conf"
    # shellcheck disable=SC1090
    source "$HOST_MANIFEST"
else
    MANIFEST_STATUS="ninguno (perfil base ligero: módulos opcionales en 0)"
fi

# Aplicar overrides CLI de forma segura (sin eval)
for mod in "${!CLI_OVERRIDES[@]}"; do
    printf -v "ENABLE_${mod^^}" '%s' "${CLI_OVERRIDES[$mod]}"
done

# Modo plan / dry-run (no requiere privilegios root ni modifica el sistema)
if [ "$DRY_RUN" = "1" ]; then
    echo "=== PLAN DE APROVISIONAMIENTO NIVEL 1 (DRY-RUN) ==="
    echo "Host objetivo : $CURRENT_HOST"
    echo "Usuario       : $CURRENT_USER"
    echo "Manifiesto    : $MANIFEST_STATUS"
    if [ -n "$ONLY_MODULE" ]; then
        echo "Modo          : solo módulo '$ONLY_MODULE' (omite núcleo base)"
    else
        echo "Modo          : núcleo base universal + módulos habilitados"
        for mod in "${AVAILABLE_MODULES[@]}"; do
            var_name="ENABLE_${mod^^}"
            printf "  - %-12s : %s\n" "$mod" "$( [ "${!var_name:-0}" = "1" ] && echo "HABILITADO" || echo "omitido" )"
        done
    fi
    exit 0
fi

if [[ $EUID -ne 0 ]]; then
    echo "Error: Este script debe ejecutarse con sudo (sudo bash ./setup/instalar.sh)" >&2
    exit 1
fi

# Helpers compartidos con setup/modules/*.sh
safe_copy() {
    local src="$1"
    local dest="$2"
    if [ -f "$dest" ]; then
        if cmp -s "$src" "$dest"; then
            return 0
        fi
        local backup_dir
        backup_dir="/var/backups/dotfiles$(dirname "$dest")"
        mkdir -p "$backup_dir"
        cp -a "$dest" "${backup_dir}/$(basename "$dest").bak.$(date +%Y%m%d_%H%M%S)"
    fi
    cp "$src" "$dest"
}

ensure_i386_multiarch() {
    if ! dpkg --print-foreign-architectures 2>/dev/null | grep -q "i386"; then
        echo "=> Habilitando arquitectura multiarch i386..."
        dpkg --add-architecture i386
        apt-get update
    fi
}

apt_install() {
    local -a apt_opts=(
        -y
        --no-install-recommends
        -o Dpkg::Options::="--force-confdef"
        -o Dpkg::Options::="--force-confold"
    )
    if DEBIAN_FRONTEND=noninteractive apt-get install "${apt_opts[@]}" "$@"; then
        return 0
    fi

    echo "=> Aviso: resolución estándar de APT falló; reintentando con trixie-backports..." >&2
    if DEBIAN_FRONTEND=noninteractive apt-get install "${apt_opts[@]}" -t trixie-backports "$@"; then
        return 0
    fi

    echo "Error: apt-get install falló para: $*" >&2
    return 1
}

run_module() {
    local mod="$1"
    local mod_file="$CURRENT_DIR/modules/${mod}.sh"
    if [ ! -f "$mod_file" ]; then
        echo "Error: No se encontró el módulo '$mod_file'." >&2
        exit 1
    fi
    # shellcheck disable=SC1090
    source "$mod_file"
    "install_module_${mod}"
}

# Modo ejecución puntual (--only <modulo>)
if [ -n "$ONLY_MODULE" ]; then
    echo "=== EJECUTANDO MÓDULO INDIVIDUAL: $ONLY_MODULE (host: $CURRENT_HOST, usuario: $CURRENT_USER) ==="
    if [ "$ONLY_MODULE" != "pseint" ]; then
        apt-get update
    fi
    run_module "$ONLY_MODULE"
    echo "=== MÓDULO '$ONLY_MODULE' COMPLETADO ==="
    exit 0
fi

echo "=== INICIANDO APROVISIONAMIENTO NIVEL 1 (HOST: $CURRENT_HOST) ==="
echo "=> Manifiesto: $MANIFEST_STATUS"
echo "=> Módulos opcionales activos: steam=$ENABLE_STEAM wine=$ENABLE_WINE kvm=$ENABLE_KVM docker=$ENABLE_DOCKER dotnet=$ENABLE_DOTNET pseint=$ENABLE_PSEINT antigravity=$ENABLE_ANTIGRAVITY netsec=$ENABLE_NETSEC vpn=$ENABLE_VPN"

# 1. Repositorios base de Debian y llave GPG de Brave
echo "=> Copiando repositorios base y llave GPG de Brave..."
mkdir -p /usr/share/keyrings /etc/apt/keyrings /etc/apt/sources.list.d /etc/apt/preferences.d /etc/apt/apt.conf.d
safe_copy "$CURRENT_DIR/etc/sources.list" /etc/apt/sources.list
safe_copy "$CURRENT_DIR/keyrings/brave-browser-archive-keyring.gpg" /usr/share/keyrings/brave-browser-archive-keyring.gpg
safe_copy "$CURRENT_DIR/etc/brave-browser-release.list" /etc/apt/sources.list.d/brave-browser-release.list

# 2. Configuraciones de sistema (/etc): sysctl, earlyoom, SSH, fsck, APT, TLP, Bluetooth
echo "=> Copiando archivos de optimización, seguridad y arranque silencioso..."
mkdir -p /etc/sysctl.d /etc/ssh/sshd_config.d /etc/default/grub.d \
    /etc/systemd/system/systemd-fsck@.service.d /etc/systemd/system/systemd-fsck-root.service.d \
    /etc/systemd /etc/bluetooth /boot/grub/themes /etc/default /etc/tlp.d

rm -f /etc/sysctl.d/99-sysctl.conf
safe_copy "$CURRENT_DIR/etc/sysctl-optimization.conf" /etc/sysctl.d/99-sysctl-optimization.conf
safe_copy "$CURRENT_DIR/etc/default/earlyoom" /etc/default/earlyoom
if [ "$CURRENT_USER" != "jorge" ] && [ "$CURRENT_USER" != "root" ]; then
    SSH_HARDENING_TMP="$(mktemp)"
    sed "s/^AllowUsers .*/AllowUsers ${CURRENT_USER}/" "$CURRENT_DIR/etc/ssh-hardening.conf" > "$SSH_HARDENING_TMP"
    safe_copy "$SSH_HARDENING_TMP" /etc/ssh/sshd_config.d/99-hardening.conf
    rm -f "$SSH_HARDENING_TMP"
else
    safe_copy "$CURRENT_DIR/etc/ssh-hardening.conf" /etc/ssh/sshd_config.d/99-hardening.conf
fi
safe_copy "$CURRENT_DIR/etc/fsck-silent.conf" /etc/systemd/system/systemd-fsck@.service.d/silent.conf
safe_copy "$CURRENT_DIR/etc/fsck-silent.conf" /etc/systemd/system/systemd-fsck-root.service.d/silent.conf
safe_copy "$CURRENT_DIR/etc/apt-no-recommends.conf" /etc/apt/apt.conf.d/99no-recommends
safe_copy "$CURRENT_DIR/etc/tlp.conf" /etc/tlp.conf
safe_copy "$CURRENT_DIR/etc/tlp.d/10-base.conf" /etc/tlp.d/10-base.conf
if [ -f "$CURRENT_DIR/etc/tlp.d/99-${CURRENT_HOST}.conf" ]; then
    safe_copy "$CURRENT_DIR/etc/tlp.d/99-${CURRENT_HOST}.conf" "/etc/tlp.d/99-${CURRENT_HOST}.conf"
fi
safe_copy "$CURRENT_DIR/etc/system.conf" /etc/systemd/system.conf

if [ -f /etc/bluetooth/main.conf ]; then
    sed -i 's/^[#[:space:]]*AutoEnable[[:space:]]*=.*/AutoEnable=false/' /etc/bluetooth/main.conf
fi

# 3. Detección condicional de hardware Dell (retroiluminación teclado)
SYS_VENDOR="$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || echo "")"
if [[ "$SYS_VENDOR" =~ ^(Dell.*|DELL.*) ]]; then
    echo "=> Hardware Dell detectado ($SYS_VENDOR). Configurando timeout de retroiluminación..."
    safe_copy "$CURRENT_DIR/etc/dell-kbd-backlight-timeout.service" /etc/systemd/system/dell-kbd-backlight-timeout.service
    systemctl daemon-reload
    systemctl enable dell-kbd-backlight-timeout.service || true
else
    echo "=> Hardware no es Dell ($SYS_VENDOR). Omitiendo servicio de teclado Dell."
fi

# 4. Provisión defensiva de Swap (8 GB en /home/swapfile si no existe swap activa y hay >12 GB libres)
echo "=> Verificando estado de la memoria swap..."
SWAP_ACTIVE="$(swapon --show --noheadings 2>/dev/null || true)"
if [[ -z "$SWAP_ACTIVE" ]]; then
    HOME_AVAIL_KB="$(df -Pk /home | awk 'NR==2 {print $4}')"
    if [ "${HOME_AVAIL_KB:-0}" -gt 12582912 ]; then
        echo "=> No se detectó swap activa. Creando /home/swapfile de 8 GB..."
        if [ ! -f /home/swapfile ]; then
            fallocate -l 8G /home/swapfile || dd if=/dev/zero of=/home/swapfile bs=1M count=8192 status=none
            chmod 600 /home/swapfile
            mkswap /home/swapfile
        fi
        if swapon /home/swapfile 2>/dev/null; then
            if ! grep -q "/home/swapfile" /etc/fstab; then
                echo "/home/swapfile none swap sw 0 0" >> /etc/fstab
            fi
        else
            echo "=> Aviso: no se pudo activar /home/swapfile (ej. filesystem incompatible); se omite entrada en /etc/fstab." >&2
        fi
    else
        echo "=> Espacio libre insuficiente en /home (<12 GB). Omitiendo creación de /home/swapfile."
    fi
else
    echo "=> Memoria swap activa detectada. Omitiendo creación de swapfile."
fi

# 5. Política de permisos (umask 022) y principio de mínimo privilegio (sin grupo input)
echo "=> Configurando umask 022 a nivel de sistema..."
if grep -q "^UMASK" /etc/login.defs; then
    sed -i 's/^UMASK.*/UMASK\t\t022/' /etc/login.defs
else
    sed -i 's/^USERGROUPS_ENAB yes/USERGROUPS_ENAB yes\nUMASK\t\t022/' /etc/login.defs
fi

# 6. Paquetes del Núcleo Base Universal (Kernel/Drivers/Hyprland/SDDM/PipeWire/FUSE/PCManFM-Qt)
echo "=> Actualizando fuentes de apt e instalando núcleo base universal..."
apt-get update
apt_install \
    curl \
    git \
    pciutils \
    build-essential \
    pkg-config \
    libssl-dev \
    openssh-server \
    ufw \
    earlyoom \
    sddm \
    qml6-module-qtquick-layouts \
    qml6-module-qtquick-controls \
    qml6-module-qtquick-effects \
    qml6-module-qtmultimedia \
    qml6-module-qtquick-virtualkeyboard \
    libqt6svg6 \
    qt5ct \
    qt6ct \
    brightness-udev \
    hyprland \
    hyprland-guiutils \
    hyprpolkitagent \
    xdg-desktop-portal-hyprland \
    mesa-vulkan-drivers \
    libgl1-mesa-dri \
    hyprpaper \
    hyprlock \
    hypridle \
    hyprpicker \
    alacritty \
    blueman \
    gnome-keyring \
    seahorse \
    sioyek \
    vlc \
    imv \
    poppler-utils \
    chafa \
    pipewire \
    wireplumber \
    pipewire-audio \
    pipewire-pulse \
    tlp \
    tlp-rdw \
    flatpak \
    brave-browser \
    pcmanfm-qt \
    lxqt-archiver \
    fuse3 \
    gvfs \
    gvfs-backends \
    gvfs-fuse \
    ffmpeg \
    ffmpegthumbnailer

# 6.1 GRUB, SDDM y detección condicional de GPU AMD (tras garantizar git, sddm y pciutils)
bash "$CURRENT_DIR/aplicar-grub-sddm.sh"

if lspci -nn 2>/dev/null | grep -iE "(VGA|3D|Display).*(AMD|Advanced Micro Devices)" >/dev/null; then
    echo "=> GPU AMD detectada. Instalando control de energía amdgpu..."
    mkdir -p /usr/local/sbin /etc/udev/rules.d /etc/systemd/system
    safe_copy "$CURRENT_DIR/amdgpu/amdgpu-powersave" /usr/local/sbin/amdgpu-powersave
    chmod +x /usr/local/sbin/amdgpu-powersave
    safe_copy "$CURRENT_DIR/amdgpu/amdgpu-performance" /usr/local/sbin/amdgpu-performance
    chmod +x /usr/local/sbin/amdgpu-performance
    safe_copy "$CURRENT_DIR/amdgpu/amdgpu-powersave.service" /etc/systemd/system/amdgpu-powersave.service
    safe_copy "$CURRENT_DIR/amdgpu/91-amdgpu-powersave.rules" /etc/udev/rules.d/91-amdgpu-powersave.rules
    systemctl enable amdgpu-powersave.service
    udevadm control --reload-rules
else
    echo "=> GPU AMD no detectada. Omitiendo servicios amdgpu."
fi

# Aplicar sysctl y habilitar TLP solo en equipos con batería (laptops)
sysctl --system >/dev/null 2>&1 || true
if compgen -G "/sys/class/power_supply/BAT*" >/dev/null 2>&1; then
    systemctl enable --now tlp.service 2>/dev/null || true
fi

# 7. FUSE, TRIM SSD, higiene de servicios/timers y optimización de GVFS
if [ -f /etc/fuse.conf ]; then
    echo "=> Habilitando user_allow_other en /etc/fuse.conf..."
    if grep -Eq '^[#[:space:]]*user_allow_other[[:space:]]*$' /etc/fuse.conf; then
        sed -i 's/^[#[:space:]]*user_allow_other[[:space:]]*$/user_allow_other/' /etc/fuse.conf
    elif ! grep -Eq '^user_allow_other[[:space:]]*$' /etc/fuse.conf; then
        echo "user_allow_other" >> /etc/fuse.conf
    fi
fi

if systemctl list-unit-files fstrim.timer >/dev/null 2>&1; then
    systemctl enable --now fstrim.timer 2>/dev/null || true
fi

if systemctl list-unit-files cups.socket >/dev/null 2>&1; then
    systemctl disable --now cups.service cups-browsed.service 2>/dev/null || true
    systemctl enable --now cups.socket 2>/dev/null || true
fi

for unused_timer in xfs_scrub_all.timer mdcheck_start.timer mdcheck_continue.timer mdmonitor-oneshot.timer; do
    if systemctl list-unit-files "$unused_timer" >/dev/null 2>&1; then
        systemctl disable --now "$unused_timer" 2>/dev/null || true
        systemctl mask "$unused_timer" 2>/dev/null || true
    fi
done

for mount_file in /usr/share/gvfs/mounts/network.mount /usr/share/gvfs/mounts/wsdd.mount; do
    if [ -f "$mount_file" ]; then
        if command -v dpkg-divert >/dev/null 2>&1; then
            if ! dpkg-divert --list "$mount_file" | grep -q "$mount_file"; then
                dpkg-divert --add --rename --divert "${mount_file}.distrib" "$mount_file"
                cp -a "${mount_file}.distrib" "$mount_file"
            fi
        fi
        sed -i 's/^AutoMount=true/AutoMount=false/' "$mount_file"
    fi
done

# 8. Demonios de seguridad base (earlyoom, SSH endurecido, UFW LAN RFC1918)
systemctl daemon-reload
systemctl enable --now earlyoom || true

if command -v sshd >/dev/null 2>&1; then
    sshd -t
    systemctl enable --now ssh
    systemctl reload ssh || true
fi

if command -v ufw >/dev/null 2>&1; then
    ufw default deny incoming >/dev/null
    ufw default allow outgoing >/dev/null
    ufw limit from 10.0.0.0/8 to any port 22 proto tcp comment 'SSH LAN RFC1918 (rate-limited)' >/dev/null
    ufw limit from 172.16.0.0/12 to any port 22 proto tcp comment 'SSH LAN RFC1918 (rate-limited)' >/dev/null
    ufw limit from 192.168.0.0/16 to any port 22 proto tcp comment 'SSH LAN RFC1918 (rate-limited)' >/dev/null
    ufw --force enable >/dev/null
fi

# 9. Flathub y aplicaciones Flatpak base
if command -v flatpak >/dev/null 2>&1; then
    flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
    flatpak install -y --noninteractive flathub com.rtosta.zapzap || true
fi

# 10. Ejecución declarativa de módulos opcionales habilitados para el host
for mod in "${AVAILABLE_MODULES[@]}"; do
    var_name="ENABLE_${mod^^}"
    if [ "${!var_name:-0}" = "1" ]; then
        run_module "$mod"
    else
        echo "=> [Módulo: $mod] Omitido (${var_name}=0)."
    fi
done

echo "=== APROVISIONAMIENTO NIVEL 1 COMPLETADO CON ÉXITO ==="
echo "Ahora instala Nix y ejecuta Home Manager para restaurar el entorno de usuario:"
echo "  1. sh <(curl -L https://install.determinate.systems/nix) install"
echo "  2. cd ~/dotfiles && ./switch"
