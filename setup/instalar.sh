#!/bin/bash
# ==============================================================================
# SCRIPT DE REPLICACIÓN DE CONFIGURACIONES DEL SISTEMA (MIGRACIÓN COMPLETA)
# ==============================================================================
# Ejecuta este script con sudo en la nueva laptop AMD.

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
   echo "Error: Este script debe ejecutarse con sudo (sudo ./instalar.sh)" >&2
   exit 1
fi

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CURRENT_USER="${SUDO_USER:-$(logname 2>/dev/null || echo "jorge")}"

# Función de copia segura con respaldo timestamped (idempotencia y rollback)
safe_copy() {
    local src="$1"
    local dest="$2"
    if [ -f "$dest" ]; then
        # Si el archivo destino ya es exactamente idéntico, no generar backups ni tocarlo
        if cmp -s "$src" "$dest"; then
            return 0
        fi
        cp -a "$dest" "${dest}.bak.$(date +%Y%m%d_%H%M%S)"
    fi
    cp "$src" "$dest"
}

echo "=== INICIANDO INSTALACIÓN DE CONFIGURACIONES DE SISTEMA ==="

# 1. Configurar fuentes de apt y llaves GPG
echo "=> Copiando llaves GPG de seguridad y repositorios..."
mkdir -p /usr/share/keyrings /etc/apt/keyrings /etc/apt/sources.list.d /etc/apt/preferences.d /etc/apt/apt.conf.d

# Restaurar sources.list base de Debian
safe_copy "$CURRENT_DIR/etc/sources.list" /etc/apt/sources.list

# Habilitar arquitectura de 32 bits (Multiarch i386) para Steam y Wine/Proton
if ! dpkg --print-foreign-architectures 2>/dev/null | grep -q "i386"; then
    echo "=> Habilitando arquitectura multiarch i386..."
    dpkg --add-architecture i386
fi

# Copiar llaves GPG locales del sistema (Brave, Microsoft .NET y Antigravity App)
safe_copy "$CURRENT_DIR/keyrings/brave-browser-archive-keyring.gpg" /usr/share/keyrings/brave-browser-archive-keyring.gpg
safe_copy "$CURRENT_DIR/keyrings/microsoft-prod.gpg" /usr/share/keyrings/microsoft-prod.gpg
safe_copy "$CURRENT_DIR/keyrings/antigravity-repo-key.gpg" /etc/apt/keyrings/antigravity-repo-key.gpg

# Copiar archivos de repositorios exactos
safe_copy "$CURRENT_DIR/etc/brave-browser-release.list" /etc/apt/sources.list.d/brave-browser-release.list
safe_copy "$CURRENT_DIR/etc/microsoft-prod.list" /etc/apt/sources.list.d/microsoft-prod.list
safe_copy "$CURRENT_DIR/etc/antigravity-app.list" /etc/apt/sources.list.d/antigravity-app.list

# 2. Copiar archivos de configuración de etc
echo "=> Copiando archivos de optimización y arranque silencioso..."
mkdir -p /etc/sysctl.d /etc/ssh/sshd_config.d /etc/default/grub.d /etc/systemd/system/systemd-fsck@.service.d /etc/systemd/system/systemd-fsck-root.service.d /etc/systemd /etc/bluetooth /boot/grub/themes /etc/default

# Limpiar configuraciones redundantes o conflictivas de sysctl
rm -f /etc/sysctl.d/99-sysctl.conf
safe_copy "$CURRENT_DIR/etc/sysctl-optimization.conf" /etc/sysctl.d/99-sysctl-optimization.conf
safe_copy "$CURRENT_DIR/etc/default/earlyoom" /etc/default/earlyoom
safe_copy "$CURRENT_DIR/etc/ssh-hardening.conf" /etc/ssh/sshd_config.d/99-hardening.conf
safe_copy "$CURRENT_DIR/etc/fsck-silent.conf" /etc/systemd/system/systemd-fsck@.service.d/silent.conf
safe_copy "$CURRENT_DIR/etc/fsck-silent.conf" /etc/systemd/system/systemd-fsck-root.service.d/silent.conf
safe_copy "$CURRENT_DIR/etc/apt-no-recommends.conf" /etc/apt/apt.conf.d/99no-recommends

# Configurar TLP modular mediante drop-ins en /etc/tlp.d/ (base universal + override por host)
mkdir -p /etc/tlp.d
safe_copy "$CURRENT_DIR/etc/tlp.conf" /etc/tlp.conf
safe_copy "$CURRENT_DIR/etc/tlp.d/10-base.conf" /etc/tlp.d/10-base.conf
CURRENT_HOST="$(hostname)"
if [ -f "$CURRENT_DIR/etc/tlp.d/99-${CURRENT_HOST}.conf" ]; then
    safe_copy "$CURRENT_DIR/etc/tlp.d/99-${CURRENT_HOST}.conf" "/etc/tlp.d/99-${CURRENT_HOST}.conf"
fi
safe_copy "$CURRENT_DIR/etc/system.conf" /etc/systemd/system.conf

# Configurar bluetooth: deshabilitar autoenable forzado para que arranque siempre apagado
if [ -f /etc/bluetooth/main.conf ]; then
    sed -i 's/^[#[:space:]]*AutoEnable[[:space:]]*=.*/AutoEnable=false/' /etc/bluetooth/main.conf
fi

# Copiar y habilitar el servicio de retroiluminación de teclado Dell (solo si el hardware es Dell)
SYS_VENDOR="$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || echo "")"
if [[ "$SYS_VENDOR" =~ ^(Dell.*|DELL.*) ]]; then
    echo "=> Hardware Dell detectado ($SYS_VENDOR). Configurando timeout de retroiluminación..."
    safe_copy "$CURRENT_DIR/etc/dell-kbd-backlight-timeout.service" /etc/systemd/system/dell-kbd-backlight-timeout.service
    systemctl daemon-reload
    systemctl enable dell-kbd-backlight-timeout.service || true
else
    echo "=> Hardware no es Dell ($SYS_VENDOR). Omitiendo servicio de teclado Dell."
fi

# Desplegar GRUB y SDDM bajo arquitectura modular e idempotente
bash "$CURRENT_DIR/aplicar-grub-sddm.sh"

# 3. Replicar control de GPU AMD (Hardware condicional)
if lspci -d ::0300 2>/dev/null | grep -iE "Advanced Micro Devices|AMD" >/dev/null; then
    echo "=> GPU AMD detectada. Instalando scripts y servicios de control de energía GPU AMD..."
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
    echo "=> GPU AMD no detectada. Omitiendo servicios de gestión amdgpu."
fi

# 4. Provisión defensiva de Swap (8 GB en /home/swapfile si no existe swap activa)
echo "=> Verificando estado de la memoria swap..."
SWAP_ACTIVE="$(swapon --show --noheadings 2>/dev/null || true)"
if [[ -z "$SWAP_ACTIVE" ]]; then
    echo "=> No se detectó memoria swap activa. Creando /home/swapfile de 8 GB..."
    if [ ! -f /home/swapfile ]; then
        fallocate -l 8G /home/swapfile || dd if=/dev/zero of=/home/swapfile bs=1M count=8192 status=none
        chmod 600 /home/swapfile
        mkswap /home/swapfile
    fi
    swapon /home/swapfile 2>/dev/null || true
    if ! grep -q "/home/swapfile" /etc/fstab; then
        echo "/home/swapfile none swap sw 0 0" >> /etc/fstab
    fi
else
    echo "=> Memoria swap activa detectada. Omitiendo creación de swapfile."
fi

# 5. Desacoplamiento de Docker de la partición raíz y permisos de usuario
echo "=> Configurando daemon de Docker con data-root en /home/docker..."
mkdir -p /home/docker /etc/docker
safe_copy "$CURRENT_DIR/etc/docker-daemon.json" /etc/docker/daemon.json
chmod 644 /etc/docker/daemon.json
if systemctl is-active --quiet docker; then
    systemctl restart docker || true
fi
if getent group docker >/dev/null 2>&1; then
    echo "=> Asegurando privilegios de ejecución de Docker para el usuario $CURRENT_USER..."
    usermod -aG docker "$CURRENT_USER" || true
fi

# 6. Seguridad de dispositivos de entrada (Principio de mínimo privilegio)
# En Wayland moderno con systemd-logind / seatd, el acceso a /dev/input/* es asignado
# de forma dinámica y segura a la sesión activa. Queda terminantemente prohibido
# agregar usuarios al grupo 'input' por riesgo crítico de keylogging local sin privilegios.

# 7. Permisos profesionales estándar a nivel de sistema
echo "=> Configurando umask 022 profesional a nivel de sistema..."
if grep -q "^UMASK" /etc/login.defs; then
    sed -i 's/^UMASK.*/UMASK\t\t022/' /etc/login.defs
else
    sed -i 's/^USERGROUPS_ENAB yes/USERGROUPS_ENAB yes\nUMASK\t\t022/' /etc/login.defs
fi

# 8. Actualizar repositorios e instalar paquetes base de Debian (Kernel/Drivers/Hyprland/SDDM)
echo "=> Actualizando fuentes de apt e instalando paquetes base del sistema..."
apt-get update
apt-get install -y --no-install-recommends \
    curl \
    git \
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
    pipewire \
    wireplumber \
    pipewire-audio \
    pipewire-pulse \
    tlp \
    tlp-rdw \
    docker.io \
    docker-cli \
    flatpak \
    brave-browser \
    antigravity-app \
    pcmanfm-qt \
    lxqt-archiver \
    fuse3 \
    gvfs \
    gvfs-backends \
    gvfs-fuse \
    ffmpeg \
    ffmpegthumbnailer || true

# 8.0 Configuración FUSE (tras garantizar la instalación de fuse3 y /etc/fuse.conf)
if [ -f /etc/fuse.conf ]; then
    echo "=> Habilitando user_allow_other en /etc/fuse.conf..."
    if grep -Eq '^[#[:space:]]*user_allow_other[[:space:]]*$' /etc/fuse.conf; then
        sed -i 's/^[#[:space:]]*user_allow_other[[:space:]]*$/user_allow_other/' /etc/fuse.conf
    elif ! grep -Eq '^user_allow_other[[:space:]]*$' /etc/fuse.conf; then
        echo "user_allow_other" >> /etc/fuse.conf
    fi
fi

# 8.0.1 Optimización de demonios de sistema: Docker bajo demanda (socket activation) y TRIM SSD semanal
if systemctl list-unit-files docker.socket >/dev/null 2>&1; then
    echo "=> Configurando Docker en modo bajo demanda (systemd socket activation)..."
    systemctl disable --now docker.service containerd.service 2>/dev/null || true
    systemctl enable --now docker.socket 2>/dev/null || true
fi
if systemctl list-unit-files fstrim.timer >/dev/null 2>&1; then
    echo "=> Habilitando TRIM semanal automático para SSD (fstrim.timer)..."
    systemctl enable --now fstrim.timer 2>/dev/null || true
fi

# 8.0.2 Higiene de servicios y timers innecesarios (CUPS bajo demanda + mask XFS/RAID)
if systemctl list-unit-files cups.socket >/dev/null 2>&1; then
    echo "=> Configurando CUPS bajo demanda (cups.socket) y deshabilitando cups-browsed..."
    systemctl disable --now cups.service cups-browsed.service 2>/dev/null || true
    systemctl enable --now cups.socket 2>/dev/null || true
fi
echo "=> Enmascarando timers de XFS y RAID mdadm sin uso..."
for unused_timer in xfs_scrub_all.timer mdcheck_start.timer mdcheck_continue.timer mdmonitor-oneshot.timer; do
    if systemctl list-unit-files "$unused_timer" >/dev/null 2>&1; then
        systemctl disable --now "$unused_timer" 2>/dev/null || true
        systemctl mask "$unused_timer" 2>/dev/null || true
    fi
done

# 8.1 Optimización de GVFS (Desactivar sondeos automáticos de red para erradicar bloqueos en exploradores)
echo "=> Optimizando servicios de montaje de GVFS (desactivando automount de red permanentemente con dpkg-divert)..."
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

# 8.2 Demonio defensivo de gestión de memoria OOM (earlyoom) y validación de SSH
echo "=> Habilitando earlyoom para prevención activa de freeze por swap thrashing..."
systemctl daemon-reload
systemctl enable --now earlyoom || true

if command -v sshd >/dev/null 2>&1; then
    echo "=> Validando y habilitando servidor SSH endurecido..."
    sshd -t
    systemctl enable --now ssh
    systemctl reload ssh || true
fi

if command -v ufw >/dev/null 2>&1; then
    echo "=> Configurando firewall UFW (deny incoming + SSH rate-limited solo en LAN RFC1918)..."
    ufw default deny incoming >/dev/null
    ufw default allow outgoing >/dev/null
    ufw limit from 10.0.0.0/8 to any port 22 proto tcp comment 'SSH LAN RFC1918 (rate-limited)' >/dev/null
    ufw limit from 172.16.0.0/12 to any port 22 proto tcp comment 'SSH LAN RFC1918 (rate-limited)' >/dev/null
    ufw limit from 192.168.0.0/16 to any port 22 proto tcp comment 'SSH LAN RFC1918 (rate-limited)' >/dev/null
    ufw --force enable >/dev/null
fi

# 9. Aprovisionar Steam nativo y controladores gráficos 32 bits (Multiarch)
echo "=> Aprovisionando Steam nativo, soporte de mandos y controladores gráficos 32 bits..."
echo "steam steam/question select I AGREE" | debconf-set-selections 2>/dev/null || true
echo "steam steam/license note" | debconf-set-selections 2>/dev/null || true
apt-get install -y --no-install-recommends \
    steam-installer \
    steam-devices \
    mesa-vulkan-drivers:i386 \
    libgl1-mesa-dri:i386 || apt-get install -y -t trixie-backports \
    steam-installer \
    steam-devices \
    mesa-vulkan-drivers:i386 \
    libgl1-mesa-dri:i386 || true

# 9.1 Aprovisionar stack Wine 10 multiarch (64/32 bits) + Winetricks para e-Sword aislado
echo "=> Aprovisionando Wine multiarch (wine, wine64, wine32:i386, winetricks, cabextract)..."
apt-get install -y --no-install-recommends \
    wine \
    wine64 \
    wine32:i386 \
    winetricks \
    cabextract || true

# 9.2 Aprovisionar stack de virtualizacion nativa KVM/QEMU + virt-manager (exclusivo jorge-terciaria)
if [ "$CURRENT_HOST" = "jorge-terciaria" ]; then
    echo "=> Host jorge-terciaria detectado. Aprovisionando KVM/QEMU + libvirt bajo demanda (/home/vms)..."
    apt-get install -y --no-install-recommends \
        qemu-kvm \
        qemu-utils \
        libvirt-daemon-system \
        libvirt-clients \
        virt-manager \
        gir1.2-spiceclientgtk-3.0 \
        dnsmasq-base \
        ovmf || true

    usermod -aG kvm,libvirt "$CURRENT_USER" || true
    mkdir -p /home/vms/iso
    chown root:libvirt /home/vms /home/vms/iso
    chmod 2775 /home/vms /home/vms/iso

    systemctl enable --now libvirtd.socket 2>/dev/null || true
    systemctl start libvirtd.service 2>/dev/null || true

    if command -v virsh >/dev/null 2>&1; then
        if virsh pool-info default >/dev/null 2>&1; then
            CURRENT_POOL_TARGET="$(virsh pool-dumpxml default | grep -oP '(?<=<path>).*(?=</path>)' || true)"
            if [ "$CURRENT_POOL_TARGET" != "/home/vms" ]; then
                virsh pool-destroy default 2>/dev/null || true
                virsh pool-undefine default 2>/dev/null || true
                virsh pool-define-as default dir --target /home/vms || true
            fi
        else
            virsh pool-define-as default dir --target /home/vms || true
        fi
        virsh pool-autostart default 2>/dev/null || true
        virsh pool-start default 2>/dev/null || true
        if virsh net-info default >/dev/null 2>&1; then
            virsh net-autostart default 2>/dev/null || true
        fi
    fi

    # Mantener libvirt y virtlogd en socket activation (0 MB RAM en reposo)
    systemctl disable --now libvirtd.service virtlogd.service 2>/dev/null || true
    systemctl enable --now libvirtd.socket virtlogd.socket 2>/dev/null || true
fi

# 10. Configurar repositorio Flatpak Flathub y aplicaciones de escritorio esenciales
echo "=> Configurando Flathub y aplicaciones Flatpak..."
if command -v flatpak >/dev/null 2>&1; then
    flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
    flatpak install -y --noninteractive flathub com.rtosta.zapzap || true
fi

# 11. Aprovisionar entorno de desarrollo .NET oficial
# NOTA DE VERSIÓN: Se instala dotnet-sdk-10.0 desde el repositorio de Microsoft para Debian 13.
# REVISIÓN OBLIGATORIA: Verificar periódicamente si esta versión sigue siendo la versión estable
# recomendada para desarrollo. En caso de requerir la versión de soporte extendido (LTS), validar
# si se debe utilizar 'dotnet-sdk-8.0' (LTS) o si .NET 10 ya es la versión general estable (GA).
echo "=> Aprovisionando SDK de .NET oficial..."
apt-get install -y --no-install-recommends dotnet-sdk-10.0 || true

# 12. Aprovisionar PSeInt en /opt (Nivel 1 - Entorno de lógica y pseudocódigo)
PSEINT_VERSION="20250314"
if [ ! -d "/opt/pseint" ]; then
    echo "=> Aprovisionando PSeInt ${PSEINT_VERSION} en /opt/pseint..."
    PSEINT_TMP="$(mktemp /tmp/pseint-XXXXXX.tgz)"
    curl -fLo "$PSEINT_TMP" "https://downloads.sourceforge.net/project/pseint/${PSEINT_VERSION}/pseint-l64-${PSEINT_VERSION}.tgz"
    tar -xzf "$PSEINT_TMP" -C /opt/
    rm -f "$PSEINT_TMP"
fi
if [ -d "/opt/pseint" ]; then
    echo "=> Asegurando wrappers, iconos y lanzador de PSeInt..."
    rm -f /usr/local/bin/pseint /usr/local/bin/wxpseint
    cat <<'EOF' > /usr/local/bin/pseint
#!/bin/sh
exec /opt/pseint/pseint "$@"
EOF
    cat <<'EOF' > /usr/local/bin/wxpseint
#!/bin/sh
exec /opt/pseint/wxPSeInt "$@"
EOF
    chmod 755 /usr/local/bin/pseint /usr/local/bin/wxpseint

    for icon_size in 16 32 48 64 128; do
        if [ -f "/opt/pseint/imgs/icon${icon_size}.png" ]; then
            install -Dm644 "/opt/pseint/imgs/icon${icon_size}.png" "/usr/share/icons/hicolor/${icon_size}x${icon_size}/apps/pseint.png"
        fi
    done
    if [ -f "/opt/pseint/imgs/icon128.png" ]; then
        install -Dm644 "/opt/pseint/imgs/icon128.png" "/usr/share/pixmaps/pseint.png"
    fi

    cat <<'EOF' > /usr/share/applications/pseint.desktop
[Desktop Entry]
Version=1.0
Name=PSeInt
GenericName=IDE de Pseudocódigo
GenericName[es]=IDE de Pseudocódigo
Comment=Entorno de desarrollo educativo para pseudocódigo
Comment[es]=Entorno de desarrollo educativo para pseudocódigo
Exec=wxpseint %F
Icon=pseint
Terminal=false
Type=Application
Categories=Development;Education;IDE;
MimeType=text/x-pseint;
StartupNotify=true
EOF
    chmod 644 /usr/share/applications/pseint.desktop
    command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database /usr/share/applications 2>/dev/null || true
fi

# 13. Enlaces globales para suites standalone en /opt (Antigravity IDE y CLI agy)
echo "=> Asegurando enlaces simbólicos en /usr/local/bin para suites en /opt..."
if [ -d "/opt/antigravity-ide" ]; then
    ln -sfn /opt/antigravity-ide/antigravity-ide /usr/local/bin/antigravity-ide
fi
if [ -x "/opt/agy/agy" ]; then
    ln -sfn /opt/agy/agy /usr/local/bin/agy
fi

echo "=== MIGRACIÓN Y RÉPLICA COMPLETADA CON ÉXITO ==="
echo "Ahora instala Nix y ejecuta Home Manager para restaurar todo el entorno de usuario:"
echo "  1. sh <(curl -L https://install.determinate.systems/nix) install"
echo "  2. cd ~/dotfiles-nix && ./switch"

