# 02.1 — Aprovisionamiento del Sistema Base (Debian)

Este documento detalla los procedimientos de aprovisionamiento ejecutados a nivel de sistema operativo (`root` / `/etc/`) mediante el orquestador [setup/instalar.sh](../../setup/instalar.sh) y el script auxiliar [setup/aplicar-grub-sddm.sh](../../setup/aplicar-grub-sddm.sh).

---

## 1. Arquitectura de Aprovisionamiento e Idempotencia

El script [setup/instalar.sh](../../setup/instalar.sh) opera como orquestador declarativo dividido en dos capas:

1. **Núcleo Base Universal (`setup/instalar.sh`):** se aplica en cualquier máquina (Hyprland, `hyprpicker`, SDDM, Alacritty, PipeWire, TLP, SSH/UFW, `earlyoom`, `pcmanfm-qt`, `lxqt-archiver`, `blueman`, `gnome-keyring`, `seahorse`, `sioyek`, `vlc`, `imv`, `poppler-utils`, `chafa`, GVFS/FUSE, `brightness-udev`, `qt5ct`/`qt6ct`, `build-essential`/`pkg-config`/`libssl-dev`, Brave, Flatpak).
2. **Módulos Opcionales (`setup/modules/*.sh`):** gobernados declarativamente por el manifiesto `hosts/<hostname>/system.conf`. Si un host nuevo no declara `system.conf` o fija variables en `0`, todos los módulos opcionales quedan deshabilitados por defecto.

| Módulo (`setup/modules/`) | Variable en `system.conf` | Alcance |
|---|---|---|
| [steam.sh](../../setup/modules/steam.sh) | `ENABLE_STEAM` | Multiarch `i386`, Mesa 32 bits, `steam-installer`, `steam-devices` |
| [wine.sh](../../setup/modules/wine.sh) | `ENABLE_WINE` | Multiarch `i386`, `wine`, `wine64`, `wine32:i386`, `winetricks`, `cabextract` |
| [kvm.sh](../../setup/modules/kvm.sh) | `ENABLE_KVM` | `qemu-kvm`, `libvirt`, `virt-manager`, `ovmf`, pool `/home/vms` bajo demanda |
| [docker.sh](../../setup/modules/docker.sh) | `ENABLE_DOCKER` | `docker.io`, `docker-cli`, `data-root` en `/home/docker`, `docker.socket` |
| [dotnet.sh](../../setup/modules/dotnet.sh) | `ENABLE_DOTNET` | Repositorio Microsoft + `dotnet-sdk-10.0` |
| [pseint.sh](../../setup/modules/pseint.sh) | `ENABLE_PSEINT` | PSeInt `20250314` en `/opt/pseint`, wrappers, iconos y `.desktop` |
| [antigravity.sh](../../setup/modules/antigravity.sh) | `ENABLE_ANTIGRAVITY` | Repositorio APT `antigravity-app` y enlaces `/opt/antigravity-ide`, `/opt/agy` |
| [netsec.sh](../../setup/modules/netsec.sh) | `ENABLE_NETSEC` | `wireshark`, `tshark`, `adb`, `debconf` setuid y pertenencia al grupo `wireshark` |
| [vpn.sh](../../setup/modules/vpn.sh) | `ENABLE_VPN` | `wireguard-tools`, `openresolv` y directorio `/etc/wireguard` (`0700`, arranque manual) |

Mecanismos de idempotencia aplicados en el despliegue:

* **Modo Estricto:** ejecutado bajo `set -euo pipefail`.
* **Respaldos con marca de tiempo fuera de `*.d/` (`safe_copy`):**
  ```bash
  safe_copy() {
      local src="$1"
      local dest="$2"
      if [ -f "$dest" ]; then
          if cmp -s "$src" "$dest"; then
              return 0
          fi
          local backup_dir="/var/backups/dotfiles$(dirname "$dest")"
          mkdir -p "$backup_dir"
          cp -a "$dest" "${backup_dir}/$(basename "$dest").bak.$(date +%Y%m%d_%H%M%S)"
      fi
      cp "$src" "$dest"
  }
  ```
  Compara origen y destino con `cmp -s` antes de sobrescribir y almacena copias previas en `/var/backups/dotfiles/`, evitando dejar archivos `.bak.*` dentro de directorios `*.d/`.
* **Instalación determinista de paquetes APT (`apt_install`):** centraliza todas las instalaciones del núcleo base y de `setup/modules/*.sh` con `DEBIAN_FRONTEND=noninteractive`, `--no-install-recommends` y `-o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold"` (preservando archivos desplegados previamente por `safe_copy` como `/etc/tlp.conf` sin prompts interactivos). Si la resolución estándar contra `trixie` falla por paquetes previos de `trixie-backports` (ej. `pipewire`, `libxkbcommon0` o `mesa`), reintenta automáticamente con `-t trixie-backports` y propaga el error si ambos intentos fallan.

---

## 2. Inventario de Llaves GPG (`setup/keyrings/`) y Plantillas de Sistema (`setup/etc/`)

### 2.1 Llaves GPG de Repositorios Externos

Las llaves se despliegan en `/usr/share/keyrings/` en lugar del comando deprecado `apt-key`:

| Archivo en repositorio | Destino en sistema | Fuente APT asociada | Capa de despliegue |
|---|---|---|---|
| [brave-browser-archive-keyring.gpg](../../setup/keyrings/brave-browser-archive-keyring.gpg) | `/usr/share/keyrings/brave-browser-archive-keyring.gpg` | [brave-browser-release.list](../../setup/etc/brave-browser-release.list) | Núcleo Base Universal (`setup/instalar.sh`) |
| [microsoft-prod.gpg](../../setup/keyrings/microsoft-prod.gpg) | `/usr/share/keyrings/microsoft-prod.gpg` | [microsoft-prod.list](../../setup/etc/microsoft-prod.list) | Módulo Opcional (`setup/modules/dotnet.sh`) |
| [antigravity-repo-key.gpg](../../setup/keyrings/antigravity-repo-key.gpg) | `/etc/apt/keyrings/antigravity-repo-key.gpg` | [antigravity-app.list](../../setup/etc/antigravity-app.list) | Módulo Opcional (`setup/modules/antigravity.sh`) |

### 2.2 Plantillas de Configuración en `setup/etc/`

| Origen en `setup/etc/` | Destino en sistema | Propósito | Capa |
|---|---|---|---|
| [sources.list](../../setup/etc/sources.list) | `/etc/apt/sources.list` | Repositorios oficiales base de Debian | Núcleo Base |
| [apt-no-recommends.conf](../../setup/etc/apt-no-recommends.conf) | `/etc/apt/apt.conf.d/99no-recommends` | Deshabilita `Install-Recommends` e `Install-Suggests` | Núcleo Base |
| [brave-browser-release.list](../../setup/etc/brave-browser-release.list) | `/etc/apt/sources.list.d/brave-browser-release.list` | Repositorio APT oficial de Brave Browser | Núcleo Base |
| [sysctl-optimization.conf](../../setup/etc/sysctl-optimization.conf) | `/etc/sysctl.d/99-sysctl-optimization.conf` | Parámetros de memoria virtual y watchdog del kernel | Núcleo Base |
| [default/earlyoom](../../setup/etc/default/earlyoom) | `/etc/default/earlyoom` | Umbrales de RAM/swap y reglas `--avoid`/`--prefer` | Núcleo Base |
| [ssh-hardening.conf](../../setup/etc/ssh-hardening.conf) | `/etc/ssh/sshd_config.d/99-hardening.conf` | Endurecimiento de OpenSSH y bloque `Match Address` RFC 1918 | Núcleo Base |
| [fsck-silent.conf](../../setup/etc/fsck-silent.conf) | `/etc/systemd/system/systemd-fsck{,-root}@.service.d/silent.conf` | Supresión de salida informativa de `systemd-fsck` | Núcleo Base |
| [system.conf](../../setup/etc/system.conf) | `/etc/systemd/system.conf` | `LogLevel=err` y `ShowStatus=error` en systemd | Núcleo Base |
| [tlp.conf](../../setup/etc/tlp.conf) | `/etc/tlp.conf` | Archivo base limpio para delegar precedencia a `/etc/tlp.d/` | Núcleo Base |
| [tlp.d/10-base.conf](../../setup/etc/tlp.d/10-base.conf) | `/etc/tlp.d/10-base.conf` | Política energética base para laptops | Núcleo Base |
| [tlp.d/99-jorge-terciaria.conf](../../setup/etc/tlp.d/99-jorge-terciaria.conf) | `/etc/tlp.d/99-<hostname>.conf` | Perfil térmico específico desplegado si coincide `$(hostname)` | Núcleo Base (condicional por host) |
| [dell-kbd-backlight-timeout.service](../../setup/etc/dell-kbd-backlight-timeout.service) | `/etc/systemd/system/dell-kbd-backlight-timeout.service` | Timeout de retroiluminación de teclado Dell | Núcleo Base (condicional DMI Dell) |
| [grub.d/10-system.cfg](../../setup/etc/grub.d/10-system.cfg), [50-grub-theme.cfg](../../setup/etc/grub.d/50-grub-theme.cfg), [99-clean-boot.cfg](../../setup/etc/grub.d/99-clean-boot.cfg) | `/etc/default/grub.d/` | Drop-ins modulares de GRUB aplicados por `aplicar-grub-sddm.sh` | Núcleo Base |
| [sddm.conf.d/10-theme.conf](../../setup/etc/sddm.conf.d/10-theme.conf), [20-wayland.conf](../../setup/etc/sddm.conf.d/20-wayland.conf), [30-general.conf](../../setup/etc/sddm.conf.d/30-general.conf), [40-users.conf](../../setup/etc/sddm.conf.d/40-users.conf) | `/etc/sddm.conf.d/` | Drop-ins modulares de SDDM aplicados por `aplicar-grub-sddm.sh` | Núcleo Base |
| [docker-daemon.json](../../setup/etc/docker-daemon.json) | `/etc/docker/daemon.json` | `data-root` en `/home/docker` y rotación de logs JSON | Módulo Opcional (`docker.sh`) |
| [microsoft-prod.list](../../setup/etc/microsoft-prod.list) | `/etc/apt/sources.list.d/microsoft-prod.list` | Repositorio APT oficial de Microsoft para Debian 13 | Módulo Opcional (`dotnet.sh`) |
| [antigravity-app.list](../../setup/etc/antigravity-app.list) | `/etc/apt/sources.list.d/antigravity-app.list` | Repositorio APT oficial de `antigravity-app` | Módulo Opcional (`antigravity.sh`) |

---

## 3. Bloques del Núcleo Base Universal (`setup/instalar.sh`)

### 3.1 Repositorios Base, Política APT y Base de Compilación Nativa
* Despliega [sources.list](../../setup/etc/sources.list), la llave [brave-browser-archive-keyring.gpg](../../setup/keyrings/brave-browser-archive-keyring.gpg) y la fuente [brave-browser-release.list](../../setup/etc/brave-browser-release.list).
* Aplica [apt-no-recommends.conf](../../setup/etc/apt-no-recommends.conf) (`APT::Install-Recommends "false"` y `APT::Install-Suggests "false"`) para evitar paquetes transitivos no solicitados.
* Mantiene `/etc/apt/sources.list.d/` libre de repositorios externos obsoletos (como HashiCorp o NodeSource), delegando las herramientas de desarrollo a Nix Flakes.
* Aprovisiona `build-essential`, `pkg-config` y `libssl-dev` para proveer el enlazador C (`gcc`/`ld`) y cabeceras OpenSSL requeridas por `cargo` y `rustup` (declarado en [modules/apps.nix](../../modules/apps.nix) junto a `$HOME/.cargo/bin` en `home.sessionPath`).

### 3.2 Gestión de Energía (TLP), Estabilidad del Kernel (`sysctl`, `earlyoom`) y Almacenamiento
* **TLP modular ([setup/etc/tlp.d/](../../setup/etc/tlp.d/)):** usa arquitectura *drop-in* con `/etc/tlp.conf` sin parámetros activos para garantizar precedencia de `/etc/tlp.d/*.conf`. Despliega [10-base.conf](../../setup/etc/tlp.d/10-base.conf) y, si existe, el override por host `99-<hostname>.conf` (por ejemplo [99-jorge-terciaria.conf](../../setup/etc/tlp.d/99-jorge-terciaria.conf)). `tlp.service` se habilita únicamente cuando existe al menos una batería en `/sys/class/power_supply/BAT*`.
* **Defensa contra congelamientos por presión de memoria (`earlyoom`):** instala `earlyoom` y despliega [setup/etc/default/earlyoom](../../setup/etc/default/earlyoom), protegiendo procesos críticos de sesión (`--avoid`) y priorizando navegadores/editores pesados (`--prefer`) cuando RAM libre < 5% y swap libre < 10%.
* **Parámetros de kernel (`sysctl`):** purga `/etc/sysctl.d/99-sysctl.conf` si existe y despliega [sysctl-optimization.conf](../../setup/etc/sysctl-optimization.conf) en `/etc/sysctl.d/99-sysctl-optimization.conf` (`vm.swappiness = 10`, `vm.vfs_cache_pressure = 50`, `kernel.nmi_watchdog = 0`).
* **Swap defensiva (`/home/swapfile`):** si `swapon --show` no reporta swap activa y `/home` dispone de más de 12 GB libres, crea de forma idempotente un archivo swap de 8 GB (`chmod 600`), lo activa con `swapon` y lo registra en `/etc/fstab`.
* **Higiene de servicios y timers:** habilita `fstrim.timer` para TRIM periódico en SSD; pasa la impresión a activación por socket (`cups.socket` habilitado; `cups.service` y `cups-browsed.service` deshabilitados) y enmascara timers sin uso en sistemas `ext4` sin RAID (`xfs_scrub_all.timer`, `mdcheck_start.timer`, `mdcheck_continue.timer`, `mdmonitor-oneshot.timer`). En sesión de usuario, [modules/desktop.nix](../../modules/desktop.nix) enmascara `filter-chain.service` de PipeWire.

Para el análisis detallado de parámetros térmicos, políticas de `tlp.d/`, `sysctl` y `earlyoom`, consultar [03-gestion-energetica-y-estabilidad.md](03-gestion-energetica-y-estabilidad.md).

### 3.3 Arranque Modular y Display Manager (`setup/aplicar-grub-sddm.sh`)
`setup/instalar.sh` invoca [setup/aplicar-grub-sddm.sh](../../setup/aplicar-grub-sddm.sh) tras instalar `git`, `sddm` y `pciutils`. El script estandariza GRUB y SDDM mediante *drop-ins* sin modificar *conffiles* monolíticos de paquetes Debian:

1. **Pre-validación sintáctica:** ejecuta `bash -n` sobre todas las plantillas `setup/etc/grub.d/*.cfg` antes de copiarlas; aborta si detecta errores de sintaxis.
2. **Purga de respaldos residuales:** elimina `/etc/default/grub.bak*` y `/etc/default/grub.d/*.bak*`.
3. **Drop-in base de GRUB (`10-system.cfg`):** despliega [10-system.cfg](../../setup/etc/grub.d/10-system.cfg) en `/etc/default/grub.d/10-system.cfg` (`GRUB_DEFAULT=0`, `GRUB_TIMEOUT=2`, `GRUB_TIMEOUT_STYLE=menu`, `GRUB_DISABLE_OS_PROBER=true`, `GRUB_DISABLE_RECOVERY=true` y línea base de kernel `quiet loglevel=2 systemd.show_status=false rd.udev.log_priority=3 nowatchdog`).
4. **Generación dinámica de hibernación (`20-resume.cfg`):** inspecciona `lsblk -no NAME,TYPE,UUID,FSTYPE` filtrando dispositivos `zram` (`$1 !~ /^zram/ && $4=="swap" && $3!=""`). Si detecta una partición swap física con UUID, genera `/etc/default/grub.d/20-resume.cfg` concatenando `resume=UUID=<UUID>` a `GRUB_CMDLINE_LINUX_DEFAULT`; en caso contrario elimina el archivo si existiera.
5. **Tema visual GRUB (`apple-dark` + `50-grub-theme.cfg`):** copia [setup/themes/apple-dark/](../../setup/themes/apple-dark) a `/boot/grub/themes/apple-dark` (si no existe) y despliega [50-grub-theme.cfg](../../setup/etc/grub.d/50-grub-theme.cfg) (`GRUB_THEME`, `GRUB_FONT`, `GRUB_GFXMODE="1920x1080,auto"`).
6. **Arranque silencioso (`99-clean-boot.cfg`):** despliega [99-clean-boot.cfg](../../setup/etc/grub.d/99-clean-boot.cfg) añadiendo `rd.systemd.show_status=false rd.udev.log_level=2 vt.global_cursor_default=0 systemd.show_status=error systemd.udev.log_level=err`. Se complementa con [setup/etc/system.conf](../../setup/etc/system.conf) (`LogLevel=err`, `ShowStatus=error`) y [setup/etc/fsck-silent.conf](../../setup/etc/fsck-silent.conf).
7. **Archivo `/etc/default/grub` mínimo y compilación:** escribe un `/etc/default/grub` mínimo (`GRUB_DEFAULT=0`, `GRUB_TIMEOUT=2`, `GRUB_DISTRIBUTOR="Debian"`, líneas de kernel vacías para no pisar *drop-ins*), valida nuevamente todos los `/etc/default/grub.d/*.cfg` con `bash -n` y ejecuta `update-grub` (o `grub-mkconfig -o /boot/grub/grub.cfg`).
8. **Purga de Plymouth:** si `dpkg -l` detecta `plymouth` o `libplymouth5` instalados, ejecuta `apt-get purge -y plymouth libplymouth5 plymouth-themes`, borra `/etc/plymouth` y `/usr/share/plymouth`, y regenera el initramfs con `update-initramfs -u`.
9. **Drop-ins de SDDM (`/etc/sddm.conf.d/`):** elimina configuraciones previas (`/etc/sddm.conf`, `/etc/sddm.conf.d/wayland.conf`) y despliega [10-theme.conf](../../setup/etc/sddm.conf.d/10-theme.conf), [20-wayland.conf](../../setup/etc/sddm.conf.d/20-wayland.conf), [30-general.conf](../../setup/etc/sddm.conf.d/30-general.conf) y [40-users.conf](../../setup/etc/sddm.conf.d/40-users.conf) (filtra shells no interactivas y fija `MaximumUid=29999` para ocultar cuentas `nixbld*`).
10. **Tema `sddm-astronaut-theme`, fondo y tipografías:**
    * Clona `https://github.com/Keyitdev/sddm-astronaut-theme.git` (`--depth 1`) en `/usr/share/sddm/themes/sddm-astronaut-theme` si no existe.
    * Copia [setup/sddm/astronaut.conf](../../setup/sddm/astronaut.conf) a `/usr/share/sddm/themes/sddm-astronaut-theme/Themes/astronaut.conf`.
    * Copia [setup/sddm/Fondo_de_Bloqueo.png](../../setup/sddm/Fondo_de_Bloqueo.png) a `/usr/share/sddm/themes/sddm-astronaut-theme/Backgrounds/Fondo_de_Bloqueo.png`.
    * Instala las fuentes del tema en `/usr/local/share/fonts/sddm-astronaut` y actualiza la caché con `fc-cache -f`.

Complementariamente, `setup/instalar.sh` aprovisiona los módulos Qt6 requeridos por el tema (`qml6-module-qtquick-layouts`, `qml6-module-qtquick-controls`, `qml6-module-qtquick-effects`, `qml6-module-qtmultimedia`, `qml6-module-qtquick-virtualkeyboard`, `libqt6svg6`), los plugins `qt5ct`/`qt6ct`, `brightness-udev` (`/usr/lib/udev/rules.d/90-brightnessctl.rules` para acceso sin root a brillo y LED de teclado) y `hyprlock`/`hypridle` vía `.deb` para proveer `/etc/pam.d/hyprlock`.

### 3.4 Hardening y Seguridad del Sistema Operativo
* **OpenSSH ([ssh-hardening.conf](../../setup/etc/ssh-hardening.conf)) y Firewall (`ufw`):** política global restrictiva (`PermitRootLogin no`, `PasswordAuthentication no`, `AuthenticationMethods publickey`, `AllowUsers <usuario>`, algoritmos modernos y `MaxAuthTries 3`) con bloque `Match Address` limitado a loopback y subredes privadas RFC 1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`). `instalar.sh` adapta `AllowUsers` si `$CURRENT_USER` difiere de `jorge`, valida con `sshd -t`, habilita `ssh.service` y configura `ufw` en `default deny incoming` con `ufw limit` hacia `22/tcp` desde RFC 1918.
* **Política Global de Umask (`022`):** fijada en `/etc/login.defs`.
* **Restricción del grupo `input` en Wayland:** en sesiones gobernadas por `systemd-logind` y `seatd`, los nodos `/dev/input/*` se asignan dinámicamente a la sesión activa. No se agrega al usuario al grupo secundario `input` para impedir que procesos sin privilegios lean eventos de teclado en segundo plano.

### 3.5 Servicios Condicionales de Hardware
* **Bluetooth desactivado en arranque:** fija `AutoEnable=false` en `/etc/bluetooth/main.conf`.
* **Teclado retroiluminado Dell:** despliega y habilita [dell-kbd-backlight-timeout.service](../../setup/etc/dell-kbd-backlight-timeout.service) únicamente si `/sys/class/dmi/id/sys_vendor` coincide con `Dell`/`DELL`.
* **Control de energía GPU AMD:** despliega `/usr/local/sbin/amdgpu-powersave`, `/usr/local/sbin/amdgpu-performance`, `amdgpu-powersave.service` y `91-amdgpu-powersave.rules` únicamente si `lspci -nn` detecta una controladora `VGA|3D|Display` de AMD (ver [02-gestion-gpu-amdgpu.md](02-gestion-gpu-amdgpu.md)).

### 3.6 Aplicaciones Aisladas (Flatpak) y Subsistema de Archivos (VFS/FUSE)
* **Flatpak y Flathub:** instala `flatpak`, registra el repositorio Flathub (`https://dl.flathub.org/repo/flathub.flatpakrepo`) e instala de forma no interactiva ZapZap (`com.rtosta.zapzap`).
* **FUSE y explorador gráfico:** instala `fuse3`, `gvfs`, `gvfs-backends`, `gvfs-fuse`, `pcmanfm-qt`, `lxqt-archiver`, `ffmpeg` y `ffmpegthumbnailer`; habilita `user_allow_other` en `/etc/fuse.conf`.
* **Desactivación de automontaje de red GVFS (`dpkg-divert`):** desvía `/usr/share/gvfs/mounts/network.mount` y `/usr/share/gvfs/mounts/wsdd.mount` mediante `dpkg-divert` y fija `AutoMount=false` para evitar emisiones de red local y persistir ante actualizaciones de `apt`.

---

## 4. Bloques de Módulos Opcionales (`setup/modules/*.sh`)

Los siguientes módulos se ejecutan solo si su variable `ENABLE_*` está en `1` dentro de `hosts/<hostname>/system.conf` o se fuerza mediante `--with-<modulo>` / `--only <modulo>`.

### 4.1 Videojuegos y Multiarch — `setup/modules/steam.sh` (`ENABLE_STEAM`)
* Habilita arquitectura `i386` (`dpkg --add-architecture i386`).
* Preconfigura debconf (`steam steam/question select I AGREE`) para instalación no interactiva.
* Instala `steam-installer`, `steam-devices` (reglas udev para mandos sin root) y controladores Mesa de 32 bits (`mesa-vulkan-drivers:i386`, `libgl1-mesa-dri:i386`) para GPUs AMD (`radv`) e Intel (`anv`).

### 4.2 Compatibilidad Win32 — `setup/modules/wine.sh` (`ENABLE_WINE`)
* Habilita arquitectura `i386`.
* Instala `wine`, `wine64`, `wine32:i386`, `winetricks` y `cabextract` directamente desde los repositorios de Debian 13 (sin repositorios externos WineHQ), usado para ejecutar e-Sword 12.2.0 en prefix aislado `~/.wine-esword` mediante `winewayland.drv` (`env -u DISPLAY`).

### 4.3 Virtualización Nativa — `setup/modules/kvm.sh` (`ENABLE_KVM`)
* Instala `qemu-kvm`, `qemu-utils`, `libvirt-daemon-system`, `libvirt-clients`, `virt-manager`, `gir1.2-spiceclientgtk-3.0`, `dnsmasq-base` y `ovmf`.
* Incorpora a `$CURRENT_USER` en los grupos `kvm` y `libvirt`.
* Configura el pool `default` de `libvirt` en `/home/vms` (creando `/home/vms/iso`, `chmod 2775`, grupo `libvirt`) y deja `libvirtd.socket` y `virtlogd.socket` en activación bajo demanda.

### 4.4 Contenedores — `setup/modules/docker.sh` (`ENABLE_DOCKER`)
* Instala `docker.io` y `docker-cli`.
* Despliega [setup/etc/docker-daemon.json](../../setup/etc/docker-daemon.json) en `/etc/docker/daemon.json` fijando `"data-root": "/home/docker"` y rotación de logs JSON (50 MB, 3 archivos) para no consumir espacio en la partición raíz `/`.
* Deshabilita `docker.service` y `containerd.service` en arranque y habilita `docker.socket` (activación bajo demanda).
* Añade a `$CURRENT_USER` al grupo `docker`.

### 4.5 Ecosistema .NET — `setup/modules/dotnet.sh` (`ENABLE_DOTNET`)
* Despliega la llave [microsoft-prod.gpg](../../setup/keyrings/microsoft-prod.gpg) y la fuente [microsoft-prod.list](../../setup/etc/microsoft-prod.list) para Debian 13 (Trixie).
* Instala `dotnet-sdk-10.0` y sus runtimes asociados para desarrollo C# y soporte de `neotest-dotnet` en Neovim.

### 4.6 Entorno de Pseudocódigo — `setup/modules/pseint.sh` (`ENABLE_PSEINT`)
* Descarga y despliega de forma idempotente PSeInt `20250314` (`wx3`/GTK3) en `/opt/pseint`.
* Genera wrappers ejecutables en `/usr/local/bin/pseint` y `/usr/local/bin/wxpseint` (`exec /opt/pseint/... "$@"`) en lugar de symlinks directos que alteran `argv[0]`.
* Instala iconos (`16`–`128 px`) en `/usr/share/icons/hicolor/` y `/usr/share/pixmaps/pseint.png`, junto al lanzador `/usr/share/applications/pseint.desktop`.

### 4.7 Suite Antigravity — `setup/modules/antigravity.sh` (`ENABLE_ANTIGRAVITY`)
* **Antigravity App (`antigravity-app`):** despliega [antigravity-repo-key.gpg](../../setup/keyrings/antigravity-repo-key.gpg) y [antigravity-app.list](../../setup/etc/antigravity-app.list). El paquete `.deb` instala el binario en `/opt/Antigravity/antigravity-app`, registra `/usr/bin/antigravity-app` vía `update-alternatives` y gestiona actualizaciones mediante `apt`.
* **Antigravity IDE (Standalone):** desplegado en `/opt/antigravity-ide/`; el módulo asegura `chrome-sandbox` (`4755`), el enlace `/usr/local/bin/antigravity-ide` y el lanzador `/usr/share/applications/antigravity-ide.desktop`.
* **Antigravity CLI (`agy`):** desplegado en `/opt/agy/agy` (en la partición raíz `/` sobre SSD) y expuesto en `/usr/local/bin/agy`, con arranque en frío inferior a 0.5 s y actualización vía `sudo agy update`.

### 4.8 Análisis de Red y Depuración Móvil — `setup/modules/netsec.sh` (`ENABLE_NETSEC`)
* Preconfigura debconf de forma no interactiva (`wireshark-common wireshark-common/install-setuid boolean true`) para habilitar la captura de paquetes mediante `dumpcap` sin requerir ejecución como `root`.
* Instala `wireshark`, `tshark` y `adb` con `DEBIAN_FRONTEND=noninteractive` y `--no-install-recommends`.
* Incorpora a `$CURRENT_USER` al grupo de sistema `wireshark` (`usermod -aG wireshark "$CURRENT_USER"`) si el grupo existe tras la instalación.

### 4.9 Cliente VPN WireGuard — `setup/modules/vpn.sh` (`ENABLE_VPN`)
* Instala `wireguard-tools` y `openresolv` (necesario para que `wg-quick` gestione `/etc/resolv.conf` junto a `NetworkManager` sin `systemd-resolved`).
* Crea `/etc/wireguard` con permisos `0700` (`root:root`). No versiona claves ni perfiles `wg0.conf` en Git y mantiene el arranque manual por defecto (`wg-quick@wg0.service` deshabilitado).
* La importación del perfil por equipo y la operación diaria se gestionan con `~/.local/bin/vpn-ctl` (`vpn-ctl import <archivo.conf>` y `vpn-ctl on|off|status`).

---

## 5. Ejecución del Script de Aprovisionamiento

Ejecutado desde la raíz del repositorio:

```bash
# Inspeccionar el plan de módulos para el host actual o uno específico (sin modificar el sistema)
bash ./setup/instalar.sh --dry-run
bash ./setup/instalar.sh --host pc-ligera --dry-run

# Despliegue completo: núcleo base + capacidades declaradas en hosts/$(hostname)/system.conf
sudo bash ./setup/instalar.sh

# Instalar únicamente un módulo opcional puntual (ej. netsec, steam o kvm)
sudo bash ./setup/instalar.sh --only netsec

# Sobreescribir una capacidad al vuelo sobre el manifiesto del host
sudo bash ./setup/instalar.sh --with-steam --without-kvm

# Aplicar el manifiesto de un host específico
sudo bash ./setup/instalar.sh --host jorge-terciaria
```

El script ejecuta automáticamente [setup/aplicar-grub-sddm.sh](../../setup/aplicar-grub-sddm.sh) (`update-grub` / `update-initramfs -u` cuando corresponde) y `udevadm control --reload-rules` si se detecta GPU AMD.
