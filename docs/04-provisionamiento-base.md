# 04 — Aprovisionamiento del Sistema Base (Debian)

Este documento detalla los procedimientos de ingeniería de sistemas ejecutados a nivel de sistema operativo (`root` / `/etc/`) mediante el script [setup/instalar.sh](../setup/instalar.sh).

---

## 1. Filosofía de Aprovisionamiento, Idempotencia y Arquitectura Modular

El script [setup/instalar.sh](../setup/instalar.sh) opera como **orquestador declarativo** dividido en dos capas:

1. **Núcleo Base Universal:** siempre se aplica en cualquier máquina (Hyprland, `hyprpicker`, SDDM, Alacritty, PipeWire, TLP, SSH/UFW, `earlyoom`, `pcmanfm-qt`, `blueman`, `gnome-keyring`, `seahorse`, `sioyek`, `vlc`, `imv`, `poppler-utils`, `chafa`, GVFS/FUSE, `brightness-udev`, `qt5ct`/`qt6ct`, Brave, Flatpak).
2. **Módulos Opcionales (`setup/modules/*.sh`):** gobernados declarativamente por el manifiesto `hosts/<hostname>/system.conf`. Si un host nuevo (por ejemplo, una PC de pocos recursos) no declara `system.conf` o fija variables en `0`, todos los módulos opcionales quedan deshabilitados por defecto.

| Módulo (`setup/modules/`) | Variable en `system.conf` | Alcance |
|---|---|---|
| `steam.sh` | `ENABLE_STEAM` | Multiarch `i386`, Mesa 32 bits, `steam-installer`, `steam-devices` |
| `wine.sh` | `ENABLE_WINE` | Multiarch `i386`, `wine`, `wine64`, `wine32:i386`, `winetricks`, `cabextract` |
| `kvm.sh` | `ENABLE_KVM` | `qemu-kvm`, `libvirt`, `virt-manager`, `ovmf`, pool `/home/vms` bajo demanda |
| `docker.sh` | `ENABLE_DOCKER` | `docker.io`, `docker-cli`, `data-root` en `/home/docker`, `docker.socket` |
| `dotnet.sh` | `ENABLE_DOTNET` | Repositorio Microsoft + `dotnet-sdk-10.0` |
| `pseint.sh` | `ENABLE_PSEINT` | PSeInt `20250314` en `/opt/pseint`, wrappers, iconos y `.desktop` |
| `antigravity.sh` | `ENABLE_ANTIGRAVITY` | Repositorio APT `antigravity-app` y enlaces `/opt/antigravity-ide`, `/opt/agy` |
| `netsec.sh` | `ENABLE_NETSEC` | `wireshark`, `tshark`, `adb` y pertenencia al grupo `wireshark` |

El script está diseñado para ejecutarse múltiples veces de forma segura sin provocar corrupción de configuraciones existentes:

* **Modo Estricto:** Ejecutado bajo `set -euo pipefail`.
* **Respaldos Automáticos Timestamped fuera de `*.d/` (`safe_copy`):**
  ```bash
  safe_copy() {
      local src="$1"
      local dest="$2"
      if [ -f "$dest" ]; then
          if cmp -s "$src" "$dest"; then
              return 0
          fi
          local backup_dir="/var/backups/dotfiles-nix$(dirname "$dest")"
          mkdir -p "$backup_dir"
          cp -a "$dest" "${backup_dir}/$(basename "$dest").bak.$(date +%Y%m%d_%H%M%S)"
      fi
      cp "$src" "$dest"
  }
  ```
  Compara el archivo con `cmp -s` antes de copiar y guarda respaldos en `/var/backups/dotfiles-nix/` (evitando ensuciar `/etc/apt/*.d/` con archivos `.bak.*`).

---

## 2. Componentes y Configuraciones Desplegadas

### 1. Repositorios de Paquetes, Política APT y Llaves GPG Seguras
* Se configuran las llaves en `/usr/share/keyrings/` (estándar moderno de Debian, descartando `apt-key` deprecado):
  * Llave oficial de Brave Browser: `brave-browser-archive-keyring.gpg` junto a la fuente [setup/etc/brave-browser-release.list](../setup/etc/brave-browser-release.list).
* Se despliega [setup/etc/apt-no-recommends.conf](../setup/etc/apt-no-recommends.conf) (`APT::Install-Recommends "false"` y `APT::Install-Suggests "false"`) para evitar paquetes transitivos innecesarios en Debian.
* Se restaura el [sources.list](../setup/etc/sources.list) base de Debian Bookworm/Trixie.
* Se mantiene `/etc/apt/sources.list.d/` estrictamente libre de repositorios de terceros para herramientas de desarrollo (las cuales se gestionan mediante Nix).

### 2. Gestión de Energía y Batería Modular con TLP ([setup/etc/tlp.d/](../setup/etc/tlp.d/))
Arquitectura 100% *drop-in* (idéntica a GRUB y SDDM) con `/etc/tlp.conf` limpio sin parámetros activos para garantizar precedencia real de `/etc/tlp.d/*.conf`:
* **Base universal ([setup/etc/tlp.d/10-base.conf](../setup/etc/tlp.d/10-base.conf)):** Política segura para cualquier laptop (100% en AC con Turbo, 60% en batería sin Turbo, `PCIE_ASPM=default`, `RUNTIME_PM_DRIVER_DENYLIST` con `ath10k_pci` y `radeon`, `WIFI_PWR=off`, umbrales de carga 75%–80%, autosuspend USB e integración `tlp-rdw`).
* **Override automático por host (`setup/etc/tlp.d/99-<hostname>.conf`):** `instalar.sh` detecta `$(hostname)` y despliega automáticamente el perfil térmico específico si existe (por ejemplo [99-jorge-terciaria.conf](../setup/etc/tlp.d/99-jorge-terciaria.conf) para el perfil silencioso de la Dell 5570 con IDs persistentes de disco y límites de Intel UHD 620).

### 3. Arranque Silencioso y Rápido (GRUB, Systemd y FSCK)
* **GRUB Silencioso ([99-clean-boot.cfg](../setup/etc/grub.d/99-clean-boot.cfg)):** Elimina mensajes ruidosos del kernel durante el POST (`quiet loglevel=3 rd.systemd.show_status=auto plymouth.enable=0`).
* **Tema Visual GRUB ([themes/apple-dark/](../setup/themes)):** Interfaz minimalista estilo macOS.
* **Systemd Silencioso ([setup/etc/system.conf](../setup/etc/system.conf)):** Configura `LogLevel=err` y `ShowStatus=error` en el gestor de servicios para suprimir salida informativa de arranque en consola.
* **Chequeo de Disco Silencioso ([fsck-silent.conf](../setup/etc/fsck-silent.conf)):** Silencia la salida innecesaria de `systemd-fsck`.

### 4. Hardening y Seguridad del Sistema Operativo
* **Endurecimiento de SSH ([ssh-hardening.conf](../setup/etc/ssh-hardening.conf)) y Firewall (`ufw`):** Política estricta global (`PermitRootLogin no`, `PasswordAuthentication no`, `AuthenticationMethods publickey`, `AllowUsers jorge`, algoritmos criptográficos modernos y `MaxAuthTries 3`) combinada con un bloque condicional `Match Address` restringido a loopback y subredes privadas RFC 1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) que habilita autenticación por llave pública o contraseña únicamente dentro de la LAN local para administración y rescate. `instalar.sh` aprovisiona `openssh-server` y `ufw`, valida `sshd -t`, habilita `ssh.service` y aplica firewall `default deny incoming` con `ufw limit` (bloqueo automático ante fuerza bruta) exclusivamente desde subredes RFC 1918 hacia el puerto `22/tcp` (agnóstico de interfaz Wi-Fi/Ethernet).
* **Política Global de Umask (`022`):** Garantiza que los archivos y directorios creados por el sistema no tengan permisos excesivos (`login.defs`).
* **Seguridad de Periféricos Wayland vs Grupo `input`:**
  En sistemas Wayland modernos gobernados por `systemd-logind` y `seatd`, los nodos `/dev/input/*` son asignados dinámicamente a la sesión gráfica activa. **Queda terminantemente prohibido agregar usuarios de forma permanente al grupo secundario `input`**, ya que permitiría a cualquier proceso no privilegiado leer todas las pulsaciones de teclado en segundo plano (vulnerabilidad crítica de keylogging).

### 5. Servicios de Hardware Específicos y Detección Condicional
* **Bluetooth Apagado en Boot:** Modificación de `AutoEnable=false` en `/etc/bluetooth/main.conf` para evitar gasto innecesario de batería al arrancar la laptop.
* **Control de Teclado Dell (Condicional):** El servicio [dell-kbd-backlight-timeout.service](../setup/etc/dell-kbd-backlight-timeout.service) solo se instala y activa si `/sys/class/dmi/id/sys_vendor` detecta hardware de fabricante Dell, garantizando portabilidad limpia en laptops HP, Lenovo u otras marcas.
* **Ahorro de Energía GPU AMD (Condicional):** Los servicios y reglas udev de `amdgpu-powersave` se despliegan exclusivamente si se detecta una controladora VGA/3D de AMD vía `lspci`.
* **Virtualización Nativa KVM/QEMU + `virt-manager` (Módulo opcional `setup/modules/kvm.sh`, `ENABLE_KVM=1`):** Aprovisiona `qemu-kvm`, `qemu-utils`, `libvirt-daemon-system`, `libvirt-clients`, `virt-manager`, `gir1.2-spiceclientgtk-3.0`, `dnsmasq-base` y `ovmf`, añade al usuario a los grupos `kvm` y `libvirt`, configura el pool `default` de `libvirt` en `/home/vms` (con `/home/vms/iso`, `chmod 2775`, grupo `libvirt`) y fija `libvirtd.socket` y `virtlogd.socket` en modo bajo demanda (0 MB de RAM en reposo).

### 6. Estabilidad del Kernel, Defensa Anti-Freeze (earlyoom) y Almacenamiento
* **Defensa Activa contra Congelamientos y Swap Thrashing (`earlyoom`):**
  El kernel de Linux por defecto no interviene mientras existan páginas que puedan ser expulsadas a swap, lo que provoca que un proceso desbocado (como renderizadores web o suites de oficina colgadas) sature la swap y genere hiperpaginación (*thrashing*) con tasas de I/O Wait superiores al 20%, congelando por completo la sesión gráfica de Wayland. Para erradicar este fallo de raíz:
  * `instalar.sh` aprovisiona el demonio nativo `earlyoom` y despliega la configuración defensiva [setup/etc/default/earlyoom](../setup/etc/default/earlyoom).
  * Monitorea la presión de memoria en tiempo real: si la RAM libre cae por debajo del 5% y la swap libre por debajo del 10%, envía `SIGTERM` y posteriormente `SIGKILL` al proceso causante.
  * Protege explícitamente componentes críticos del escritorio (`--avoid '^(Hyprland|sddm|systemd|dbus-daemon|pipewire|wireplumber|waybar|alacritty|sshd|bash)$'`).
  * Prioriza la eliminación selectiva de procesos pesados desbocados (`--prefer '^(QtWebEngineProcess|chrome|brave|firefox|DesktopEditors|editors_helper)$'`), garantizando que la máquina mantenga fluidez total y nunca requiera un reinicio forzado.
* **Optimización de Parámetros de Kernel (`sysctl-optimization.conf`):**
  Despliega `/etc/sysctl.d/99-sysctl-optimization.conf` fijando `vm.swappiness = 10` (evita expulsiones prematuras a disco), `vm.vfs_cache_pressure = 50` (mantiene metadatos de archivos en RAM mitigando la latencia del disco mecánico `/home`) y `kernel.nmi_watchdog = 0` (ahorro de ciclos de CPU y apagado limpio), purgando cualquier archivo conflictivo legacy.
* **Memoria de Intercambio Defensiva (Swap 8 GB en `/home/swapfile`):** Si el sistema no cuenta con partición swap activa, `instalar.sh` crea y configura de forma idempotente un archivo swap de 8 GB en `/home/swapfile` (aprovechando el espacio mayoritario de `/home`) y lo registra en `/etc/fstab`. Esto elimina los cierres abruptos por el *OOM Killer* del kernel en cargas pesadas de desarrollo o emulación.
* **Desacoplamiento de Docker (`/home/docker`) y Socket Activation:** Se instalan los paquetes nativos `docker.io` y `docker-cli`, y se aprovisiona declarativamente [setup/etc/docker-daemon.json](../setup/etc/docker-daemon.json) en `/etc/docker/daemon.json` fijando `"data-root": "/home/docker"` y limitación de logs JSON a 50 MB (3 archivos rotativos) para no saturar los ~46 GB de la partición raíz `/`. Para evitar consumo de RAM y CPU en reposo, `instalar.sh` deshabilita `docker.service` y `containerd.service` en el arranque y habilita únicamente `docker.socket` (activación bajo demanda al ejecutar cualquier comando `docker`), además de activar `fstrim.timer` para TRIM semanal automático en SSD.
* **Higiene de Servicios y Timers del Sistema:** `instalar.sh` pasa la impresión a modo bajo demanda (`cups.socket` habilitado; `cups.service` y `cups-browsed.service` deshabilitados para evitar escaneo continuo de red y colas duplicadas) y enmascara los timers sin uso en discos `ext4` sin RAID (`xfs_scrub_all.timer`, `mdcheck_start.timer`, `mdcheck_continue.timer`, `mdmonitor-oneshot.timer`). A nivel de sesión de usuario, [modules/desktop.nix](../modules/desktop.nix) enmascara declarativamente `filter-chain.service` de PipeWire mediante enlace a `/dev/null`.
* **Privilegios de Usuario para Contenedores:** `instalar.sh` asegura automáticamente la pertenencia de `$CURRENT_USER` al grupo de sistema `docker` para permitir la invocación sin privilegios de `sudo`.

### 7. Display Manager y Seguridad PAM (SDDM e Hyprlock)
Para garantizar la autenticación correcta y el bloqueo de pantalla en Wayland:
* **Arquitectura Drop-In de SDDM ([setup/etc/sddm.conf.d/](../setup/etc/sddm.conf.d/)):** Divide la configuración en `10-theme.conf`, `20-wayland.conf`, `30-general.conf` y `40-users.conf` (filtra shells no interactivas y fija `MaximumUid=29999` para ocultar cuentas `nixbld*` en el login).
* **Módulos Qt6 de SDDM y Plugins de Plataforma Qt (`qt5ct` / `qt6ct`):** Se aprovisionan `qml6-module-qtquick-layouts`, `qml6-module-qtquick-controls`, `qml6-module-qtquick-effects`, `qml6-module-qtmultimedia`, `qml6-module-qtquick-virtualkeyboard` y `libqt6svg6` (requeridos por el tema `sddm-astronaut-theme`), junto a `qt5ct` y `qt6ct` para proveer los plugins nativos `libqt5ct.so` y `libqt6ct.so` que permiten a las aplicaciones Qt de Debian (`pcmanfm-qt`, `lxqt-archiver`, `sioyek`, `vlc`) aplicar la configuración declarativa de tema oscuro y tipografía.
* **Reglas udev de Brillo de Hardware (`brightness-udev`):** Se instala en Nivel 1 para proveer `/usr/lib/udev/rules.d/90-brightnessctl.rules`, garantizando permisos de escritura sin root sobre `/sys/class/backlight/*` y `/sys/class/leds/dell::kbd_backlight` para el binario `brightnessctl` gestionado por Nix en Nivel 2.
* **Integración PAM de Hyprlock:** `hyprlock` e `hypridle` se instalan a nivel de sistema (.deb) para proveer el conffile `/etc/pam.d/hyprlock`. Esto garantiza que el desbloqueo de pantalla autentique contra los módulos PAM nativos de Debian sin desajustes de librerías.

### 8. Aprovisionamiento de Aplicaciones Gráficas Aisladas (Flatpak)
Para dotar al sistema de clientes de comunicación y aplicaciones de escritorio de terceros sin generar conflictos de enlaces dinámicos con Mesa/AMDGPU:
* Instalación automatizada del paquete base `flatpak` dentro del lote esencial de Debian.
* Registro criptográfico del repositorio oficial de Flathub (`https://dl.flathub.org/repo/flathub.flatpakrepo`).
* Despliegue desatendido de ZapZap (`com.rtosta.zapzap`) para soporte completo de WhatsApp Web con bandeja de sistema y aceleración de hardware.

### 9. Subsistema de Archivos, VFS y Desacoplamiento FUSE
Para garantizar que el explorador de archivos y las operaciones de entrada/salida no sufran bloqueos síncronos ni congelamiento de la interfaz gráfica GTK:
* **Instalación explícita de `fuse3` y Habilitación de FUSE Multi-usuario (`/etc/fuse.conf`):** Se aprovisiona explícitamente `fuse3` junto a `gvfs-fuse` y, una vez instalado, se activa de forma idempotente `user_allow_other` en `/etc/fuse.conf` para permitir el aislamiento seguro y desacoplamiento de permisos entre demonios VFS de usuario y el kernel.
* **Stack Completo del Explorador Gráfico (Qt6 / Wayland):** Despliegue automatizado de `pcmanfm-qt` (explorador ligero nativo Qt6/Wayland sin demonios residentes) y `lxqt-archiver` (gestor de archivos comprimidos integrado).
* **Capa de Abstracción VFS de Usuario:** Instalación de `gvfs`, `gvfs-backends` y `gvfs-fuse` para soporte de papelera, dispositivos MTP/USB y compatibilidad FUSE en diálogos de archivo GTK.
* **Procesamiento Multimedia y Miniaturas:** Instalación de `ffmpeg` y `ffmpegthumbnailer` a nivel de sistema base (.deb) para garantizar enlace directo con los controladores Mesa (`radeonsi_dri.so`), aceleración por hardware VA-API y generación eficiente de vistas previas locales.
* **Optimización Defensiva de Montajes GVFS (`dpkg-divert`):** Desactivación permanente de `AutoMount=true` en `/usr/share/gvfs/mounts/network.mount` y `wsdd.mount` protegida con `dpkg-divert` para erradicar emisiones síncronas de broadcast en red local y llamadas fallidas al demonio `wsdd`, resistiendo futuras actualizaciones de `apt`.

### 10. Purga de Repositorios de Terceros Obsoletos (HashiCorp / NodeSource)
Para erradicar dependencias externas frágiles que degradan el tiempo de ejecución de `apt update` o provocan fallos por expiración de llaves GPG:
* Se eliminaron todas las listas y llaves de HashiCorp y NodeSource en `/etc/apt/`.
* Todo el stack de desarrollo (Node.js 22, pnpm, formatters y utilidades de infraestructura) se delega exclusivamente al motor hermético de Nix Flakes.

### 11. Plataforma de Videojuegos y Soporte Multiarch (Steam y Mesa 32 bits)
Para habilitar videojuegos nativos y de Windows (mediante la capa de compatibilidad Proton) con aceleración gráfica completa por hardware:
* **Habilitación de Arquitectura de 32 bits (`dpkg --add-architecture i386`):** Requerida para que el gestor de paquetes de Debian resuelva y descargue binarios y librerías dinámicas de 32 bits utilizadas por gran parte del catálogo de videojuegos de PC.
* **Componentes `contrib` y `non-free` en APT:** Permiten el acceso al metapaquete instalador oficial `steam-installer`.
* **Controladores Gráficos Multi-Fabricante de 32 bits (`mesa-vulkan-drivers:i386`, `libgl1-mesa-dri:i386`):** Proveen soporte Vulkan y OpenGL tanto para GPUs AMD Radeon (`radv`) como para GPUs integradas Intel Iris Xe/UHD (`anv`), garantizando compatibilidad universal en laptops de cualquier marca.
* **Soporte de Mandos Plug-and-Play (`steam-devices`):** Despliega reglas udev a nivel de kernel para permitir el emparejamiento y uso de controladores de PlayStation (DualShock/DualSense), Xbox y Nintendo Switch Pro sin requerir privilegios de superusuario.
* **Pre-configuración No Interactiva en Debconf:** Aceptación automatizada de las licencias requeridas por Valve (`steam steam/question select I AGREE`) para ejecuciones desatendidas y reproducibles.
* **Stack Wine 10 Multiarch (`wine`, `wine64`, `wine32:i386`, `winetricks`, `cabextract`):** Aprovisionado nativamente desde Debian 13 (sin repositorios externos WineHQ) para ejecutar **e-Sword 12.2.0** en un prefix virgen `win32` (`~/.wine-esword`) utilizando el driver nativo Wayland de Wine 10 (`winewayland.drv` mediante `env -u DISPLAY`).

### 12. Ecosistema de Desarrollo .NET Oficial y Base de Compilación Nativa (C/Rust)
Para garantizar compatibilidad nativa con Neovim (`neotest-dotnet`), depuradores C# y compilación de crates nativos de Rust/C sin fricciones con librerías dinámicas FHS:
* Se aprovisiona la llave oficial de Microsoft (`microsoft-prod.gpg`) y el repositorio oficial [setup/etc/microsoft-prod.list](../setup/etc/microsoft-prod.list) para Debian 13 (Trixie).
* Despliegue automatizado del SDK oficial `dotnet-sdk-10.0` y los runtimes asociados.
* **Base de compilación nativa (`build-essential`, `pkg-config`, `libssl-dev`):** Proveen el linker C (`gcc`/`ld`) y cabeceras OpenSSL requeridas por `cargo` y `rustup` (declarado en [modules/apps.nix](../modules/apps.nix) junto a `$HOME/.cargo/bin` en `home.sessionPath`) para compilar proyectos Rust con enlaces nativos del sistema.

### 13. Ecosistema Antigravity (APT Nivel 1 y Suites Standalone en `/opt`)
La suite de desarrollo Antigravity se aprovisiona siguiendo la separación estándar de Nivel 1:
* **Antigravity App (`antigravity-app`):** Aprovisionada vía repositorio APT oficial [setup/etc/antigravity-app.list](../setup/etc/antigravity-app.list) y llave GPG [setup/keyrings/antigravity-repo-key.gpg](../setup/keyrings/antigravity-repo-key.gpg). El paquete `.deb` instala el binario en `/opt/Antigravity/antigravity-app`, registra `/usr/bin/antigravity-app` mediante `update-alternatives`, provee `/usr/share/applications/antigravity-app.desktop` (manejador de `x-scheme-handler/antigravity`) y gestiona actualizaciones automáticas vía `apt`.
* **Antigravity IDE (Standalone):** Desplegado en `/opt/antigravity-ide/` y expuesto globalmente mediante enlace en `/usr/local/bin/antigravity-ide`. Se erradica la ubicación anterior en `~/.local/share/antigravity-ide` para unificar el estándar de Nivel 1.
* **Antigravity CLI (`agy`):** Desplegado en `/opt/agy/agy` (en la partición raíz `/` sobre SSD) y expuesto globalmente en `/usr/local/bin/agy`, unificado con el estándar Nivel 1 de `/opt/` para arranque en frío instantáneo (< 0.5 s) y actualización vía `sudo agy update`.

### 14. Entorno de Lógica y Pseudocódigo (PSeInt en `/opt`)
* Se aprovisiona de forma idempotente **PSeInt `20250314`** (`wx3`/GTK3) en `/opt/pseint` mediante descarga verificada desde SourceForge.
* En lugar de symlinks directos (que alteran `argv[0]` y rompen la resolución interna de `bin/` y `pseint.dir`), `instalar.sh` genera wrappers ejecutables en `/usr/local/bin/pseint` y `/usr/local/bin/wxpseint` (`exec /opt/pseint/... "$@"`).
* Instala los iconos oficiales (`16`–`128 px`) en `/usr/share/icons/hicolor/` y `/usr/share/pixmaps/pseint.png`, y declara el lanzador `/usr/share/applications/pseint.desktop` (integrado con Rofi y con el atajo `Super + P`).

---

## 3. Ejecución del Script de Aprovisionamiento

En una máquina nueva o tras actualizar configuraciones en `setup/etc/` (ejecutado desde la raíz del repositorio):

```bash
# Inspeccionar el plan de módulos para el host actual o uno futuro (sin modificar nada)
bash ./setup/instalar.sh --dry-run
bash ./setup/instalar.sh --host pc-ligera --dry-run

# Despliegue completo: núcleo base + capacidades declaradas en hosts/$(hostname)/system.conf
sudo bash ./setup/instalar.sh

# Instalar únicamente un módulo opcional puntual (ej. Steam o KVM)
sudo bash ./setup/instalar.sh --only steam

# Sobreescribir una capacidad al vuelo sobre el manifiesto del host
sudo bash ./setup/instalar.sh --with-steam --without-kvm

# Aplicar el manifiesto de un host específico
sudo bash ./setup/instalar.sh --host jorge-terciaria
```
El script reportará cada fase con indicadores legibles y ejecutará `update-grub` y `udevadm control --reload-rules` de forma automática.
