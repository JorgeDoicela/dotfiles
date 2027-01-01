# 01.3 — Inventario Completo de Archivos y Carpetas del Repositorio

Este documento constituye el catálogo técnico exhaustivo de todos los archivos y directorios versionados en el repositorio `dotfiles` (excluyendo la carpeta interna `.git/`). Para cada archivo o conjunto homogéneo de recursos estáticos se documenta su ubicación relativa, su capa arquitectónica, su responsabilidad técnica exacta y su ruta de destino tras el despliegue en el sistema operativo.

---

## 1. Raíz del Repositorio, Integración Continua y Gobernanza

### 1.1 Archivos en la Raíz del Repositorio

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`.gitignore`](../../.gitignore) | Raíz / Git | Define exclusiones de seguimiento Git (cachés locales, enlaces `result`, archivos temporales y respaldos locales). | Solo repositorio |
| [`LICENSE`](../../LICENSE) | Raíz / Legal | Licencia de uso y distribución del repositorio. | Solo repositorio |
| [`README.md`](../../README.md) | Raíz / Docs | Punto de entrada del repositorio con resumen de arquitectura, requisitos previos y comandos de despliegue rápido. | Solo repositorio |
| [`flake.nix`](../../flake.nix) | Raíz / Nix | Punto de entrada del Flake: declara entradas (`nixpkgs`, `home-manager`), auto-descubre hosts bajo `hosts/` y expone `homeConfigurations` y `checks`. | Evaluado hacia `/nix/store/` |
| [`flake.lock`](../../flake.lock) | Raíz / Nix | Archivo de bloqueo criptográfico que fija las revisiones exactas (commit y hash SRI) de todas las entradas del Flake. | Solo repositorio |
| [`user.nix`](../../user.nix) | Raíz / Nix | Parámetros centralizados de identidad de usuario (`username`, `homeDirectory`, `gitName`, `gitEmail`, firma SSH y distribución de teclado). | Evaluado hacia `/nix/store/` |
| [`home.nix`](../../home.nix) | Raíz / Nix | Configuración común de Home Manager: `stateVersion`, `sessionPath`, `sessionVariables` globales (Wayland/GTK/Qt/Electron), paquetes base e importación de `modules/*.nix`. | Evaluado hacia `/nix/store/` y activado en `~/.profile` / `~/.nix-profile/` |
| [`switch`](../../switch) | Raíz / Script | Orquestador de despliegue de Nivel 2: detecta el hostname (o `--host`), valida y aplica `home-manager switch --flake .#<host>`. | Solo repositorio (ejecutado en sitio con `./switch`) |

### 1.2 Integración Continua (`.github/`)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`ci.yml`](../../.github/workflows/ci.yml) | CI / GitHub Actions | Pipeline automatizado de validación: evalúa el Flake (`nix flake check`), verifica sintaxis de scripts shell y valida la integridad de las configuraciones por host. | Solo repositorio (ejecutado en GitHub Actions) |

### 1.3 Contexto y Directrices de Agentes (`.agents/`)

Referencia informativa de los archivos de gobernanza y conocimiento operativo del repositorio para asistentes de ingeniería (no forman parte del despliegue en el sistema operativo).

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`AGENTS.md`](../../.agents/AGENTS.md) | Gobernanza / Agentes | Reglas de ingeniería, estándares Desktop IaC, protocolo de validación (`nix flake check .`) y separación Debian/Nix. | Solo repositorio |
| [`memory.md`](../../.agents/memory.md) | Gobernanza / Agentes | Registro persistente de decisiones arquitectónicas y restricciones técnicas críticas del proyecto. | Solo repositorio |
| [`SKILL.md`](../../.agents/skills/desktop-iac/SKILL.md) | Gobernanza / Agentes | Guía operativa y flujos de trabajo de la skill `desktop-iac` para mantenimiento de hosts y módulos. | Solo repositorio |

---

## 2. Perfiles de Hosts (`hosts/`)

Cada subdirectorio bajo `hosts/` aísla las características de hardware, geometría de pantallas, perfil de rendimiento visual y módulos de Nivel 1 de una estación de trabajo específica.

### 2.1 Plantilla de Referencia (`hosts/example/`)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`default.nix`](../../hosts/example/default.nix) | Host / Nix | Plantilla base de configuración Home Manager (`mySystem`) y enlace a `monitors.conf` para incorporar nuevas máquinas. | Evaluado hacia `/nix/store/` |
| [`monitors.conf`](../../hosts/example/monitors.conf) | Host / Hyprland | Plantilla declarativa de disposición de monitores a escala nativa `1.0`. | `~/.config/hypr/monitors.conf` (en hosts derivados) |
| [`system.conf`](../../hosts/example/system.conf) | Host / Nivel 1 | Manifiesto base de módulos opcionales de Nivel 1 (`ENABLE_*=0` por defecto para perfil ligero universal). | Leído por `setup/instalar.sh` (Solo repositorio) |

### 2.2 Estación `jorge-terciaria` (`hosts/jorge-terciaria/`)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`default.nix`](../../hosts/jorge-terciaria/default.nix) | Host / Nix | Perfil Home Manager para panel 1080p: tipografía `11pt`, Waybar `13px`, cursor `24px`, sensibilidad de touchpad calibrada (`0.35` / `0.27`) y perfil visual asignado. | Evaluado hacia `/nix/store/` |
| [`monitors.conf`](../../hosts/jorge-terciaria/monitors.conf) | Host / Hyprland | Definición de salida `eDP-1` en resolución nativa 1080p a escala `1.0` y asignación de workspaces. | `~/.config/hypr/monitors.conf` |
| [`system.conf`](../../hosts/jorge-terciaria/system.conf) | Host / Nivel 1 | Manifiesto declarativo de módulos opcionales habilitados para `jorge-terciaria` (consumido por `setup/instalar.sh`). | Leído por `setup/instalar.sh` (Solo repositorio) |

### 2.3 Estación `jorge-secundaria` (`hosts/jorge-secundaria/`)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`default.nix`](../../hosts/jorge-secundaria/default.nix) | Host / Nix | Perfil Home Manager para panel 768p compacto: tipografía `9pt`, Waybar `11px`, cursor `20px`, configuración de barras multi-monitor y parámetros de rendimiento. | Evaluado hacia `/nix/store/` |
| [`monitors.conf`](../../hosts/jorge-secundaria/monitors.conf) | Host / Hyprland | Disposición dual `eDP-1` + `HDMI-A-1` a escala `1.0` con compensación de franja dañada (`addreserved 0, 0, 228, 0` en `eDP-1`). | `~/.config/hypr/monitors.conf` |
| [`system.conf`](../../hosts/jorge-secundaria/system.conf) | Host / Nivel 1 | Manifiesto declarativo de módulos opcionales habilitados para `jorge-secundaria` (consumido por `setup/instalar.sh`). | Leído por `setup/instalar.sh` (Solo repositorio) |

---

## 3. Módulos Home Manager (`modules/`)

Contienen la lógica declarativa compartida por el 100% de los hosts, parametrizada mediante las opciones definidas en `options.mySystem`.

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`apps.nix`](../../modules/apps.nix) | Módulo HM | Declara aplicaciones CLI/GUI de usuario (Neovim, Yazi, Fastfetch, LSD, Rclone, `_7zz`, Node.js 22, uv, rustup, Typst, LibreOffice), configura Alacritty tipado, parametriza `brave-flags.conf`/`chromium-flags.conf`/`electron-flags.conf`, despliega `raw_configs/` de aplicaciones, crea el servicio systemd `rclone-gdrive` (montaje FUSE en `~/.local/share/gdrive` enlazado a `~/Drive`) y genera overrides `.desktop` (incluyendo `NoDisplay=true` para utilidades redundantes y `display-im7.q16`). | `/nix/store/`, `~/.config/*`, `~/.config/systemd/user/rclone-gdrive.service`, `~/.local/share/applications/*.desktop` |
| [`desktop.nix`](../../modules/desktop.nix) | Módulo HM | Declara paquetes del ecosistema Wayland/Hyprland, servicios de usuario (`swaync`, `swayosd`, `wlsunset`, `hyprshell`, `kbd-backlight`, `hyprland-session.target`), enmascara `filter-chain.service`, `hyprpaper.service`, `hypridle.service`, `hyprsunset.service` y `obex.service`, declara el drop-in `hyprpolkitagent.service.d/override.conf` y supresiones XDG en `autostart/`, interpola plantillas de Hyprland/Waybar/Rofi/SwayNC/SwayOSD/Hyprshell/Swappy y enlaza `pcmanfm-qt` y portales XDG. | `/nix/store/`, `~/.config/hypr/*`, `~/.config/waybar/*`, `~/.config/rofi/*`, `~/.config/swaync/*`, `~/.config/swayosd/*`, `~/.config/hyprshell/*`, `~/.config/wlogout/*`, `~/.config/swappy/config`, `~/.config/pcmanfm-qt/default/settings.conf`, `~/.config/xdg-desktop-portal/portals.conf`, `~/.config/autostart/*`, `~/.config/systemd/user/*` |
| [`scripts.nix`](../../modules/scripts.nix) | Módulo HM | Despliega scripts ejecutables desde `raw_configs/scripts/`, `raw_configs/hypr/scripts/screenshot.sh` y `setup/amdgpu/`, además de generar wrappers declarativos (`rofi-launcher`, `brave-browser`, `zoom`, `zapzap`, `steam`, `esword`) y el lanzador `esword.desktop`. | `~/.local/bin/*` y `~/.local/share/applications/esword.desktop` |
| [`shell.nix`](../../modules/shell.nix) | Módulo HM | Configura de forma declarativa Git (firma SSH, rebase, histogram diff, rerere), Delta, GitHub CLI, Zoxide, Bat, Direnv + nix-direnv, Tmux, Xresources, Starship, FZF y Zsh (aliases, autosuggestions, syntax highlighting y función wrapper `y` para Yazi). | `~/.config/git/config`, `~/.config/tmux/tmux.conf`, `~/.config/starship.toml`, `~/.zshrc`, `~/.Xresources`, `~/.config/bat/*`, `~/.config/gh/*` |
| [`style.nix`](../../modules/style.nix) | Módulo HM | Define el contrato tipado `options.mySystem` (escalado tipográfico, `performanceProfile`, `cursorTheme`/`cursorPackage`, `backlightDevice`, geometría de Waybar/Rofi/SwayNC/SwayOSD/Hyprshell) y aplica la estética unificada (GTK WhiteSur-Dark, iconos Tela-circle-dark, cursor `macOS` vía `apple-cursor`, DConf `prefer-dark`, Qt5CT/Qt6CT, `xsettingsd` y `fontconfig/fonts.conf` con `<dir>~/.nix-profile/share/fonts</dir>`). | `~/.config/gtk-3.0/*`, `~/.config/gtk-4.0/*`, `~/.config/qt5ct/qt5ct.conf`, `~/.config/qt6ct/qt6ct.conf`, `~/.config/xsettingsd/xsettingsd.conf`, `~/.config/fontconfig/fonts.conf`, `~/.local/share/themes/*`, `~/.local/share/icons/*`, `~/.themes/*`, `~/.icons/*` |

---

## 4. Aprovisionamiento Nivel 1 (`setup/`)

Capa imperativa idempotente ejecutada con privilegios de superusuario sobre Debian para configurar kernel, controladores, servicios de sistema, repositorios APT, arranque y módulos opcionales.

### 4.1 Orquestadores Principales (`setup/`)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`instalar.sh`](../../setup/instalar.sh) | Nivel 1 Setup | Orquestador maestro de Nivel 1: procesa flags (`--host`, `--only`, `--with-*`, `--without-*`, `--dry-run`), carga `hosts/<host>/system.conf`, despliega `/etc/*`, configura swap defensivo, instala el núcleo base universal de Debian, detecta hardware Dell/AMD, endurece SSH/UFW, optimiza GVFS/FUSE y ejecuta módulos habilitados. | Solo repositorio (orquestador de despliegue hacia `/etc/`, `/usr/`, `/boot/`, `/var/`) |
| [`aplicar-grub-sddm.sh`](../../setup/aplicar-grub-sddm.sh) | Nivel 1 Setup | Estandariza GRUB y SDDM mediante arquitectura drop-in: valida sintaxis con `bash -n`, detecta swap física (excluyendo `zram`) para generar `20-resume.cfg`, despliega tema `apple-dark`, purga Plymouth, compila `grub.cfg` y despliega `sddm-astronaut-theme` y drop-ins de SDDM. | `/etc/default/grub`, `/etc/default/grub.d/*`, `/boot/grub/grub.cfg`, `/boot/grub/themes/apple-dark/`, `/etc/sddm.conf.d/*`, `/usr/share/sddm/themes/sddm-astronaut-theme/` |

### 4.2 Módulos Opcionales de Nivel 1 (`setup/modules/`)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`antigravity.sh`](../../setup/modules/antigravity.sh) | Nivel 1 Setup | Agrega repositorio APT y llave GPG de Antigravity, instala la suite y gestiona enlaces en `/opt/antigravity-ide` y `/opt/agy`. | `/etc/apt/keyrings/antigravity-repo-key.gpg`, `/etc/apt/sources.list.d/antigravity-app.list`, `/opt/antigravity-ide`, `/opt/agy` |
| [`docker.sh`](../../setup/modules/docker.sh) | Nivel 1 Setup | Instala Docker desacoplado con `data-root` en `/home/docker`, copia `daemon.json` y configura activación bajo demanda mediante `docker.socket`. | `/etc/docker/daemon.json`, `/home/docker/`, unidades systemd `docker.socket` / `docker.service` |
| [`dotnet.sh`](../../setup/modules/dotnet.sh) | Nivel 1 Setup | Registra el repositorio oficial de Microsoft y su llave GPG e instala el SDK de .NET. | `/usr/share/keyrings/microsoft-prod.gpg`, `/etc/apt/sources.list.d/microsoft-prod.list`, paquetes `dotnet-sdk-*` |
| [`kvm.sh`](../../setup/modules/kvm.sh) | Nivel 1 Setup | Aprovisiona virtualización nativa KVM/QEMU, `libvirt` y `virt-manager` bajo demanda con almacenamiento de imágenes en `/home/vms`. | `/home/vms/`, paquetes KVM/QEMU/libvirt y permisos de grupo `libvirt`/`kvm` |
| [`netsec.sh`](../../setup/modules/netsec.sh) | Nivel 1 Setup | Instala herramientas de análisis de tráfico de red y depuración móvil (`wireshark`, `tshark`, `adb`) con permisos de captura para el usuario. | Binarios del sistema en `/usr/bin/` y grupo `wireshark` |
| [`vpn.sh`](../../setup/modules/vpn.sh) | Nivel 1 Setup | Instala cliente VPN WireGuard (`wireguard-tools`, `openresolv`) y crea `/etc/wireguard` (`0700`) con arranque manual por defecto. | Binarios en `/usr/bin/` y `/etc/wireguard/` |
| [`pseint.sh`](../../setup/modules/pseint.sh) | Nivel 1 Setup | Descarga e instala PSeInt en `/opt/pseint` junto con wrappers ejecutables, iconos y entrada de escritorio XDG. | `/opt/pseint/`, `/usr/local/bin/pseint`, `/usr/share/applications/pseint.desktop` |
| [`steam.sh`](../../setup/modules/steam.sh) | Nivel 1 Setup | Habilita multiarch `i386`, instala Steam nativo de Debian, controladores gráficos Mesa 32-bit y soporte de mandos (`steam-devices`). | `/usr/games/steam`, librerías Mesa `i386`, reglas udev de mandos |
| [`wine.sh`](../../setup/modules/wine.sh) | Nivel 1 Setup | Habilita multiarch `i386` e instala el stack Wine 10 (64/32 bits) y `winetricks` para ejecutar aplicaciones Windows aisladas (como e-Sword en `~/.wine-esword`). | `/usr/bin/wine`, `/usr/bin/winetricks` y librerías multiarch `i386` |

### 4.3 Configuraciones del Sistema (`setup/etc/`)

#### Archivos en la raíz de `setup/etc/`

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`antigravity-app.list`](../../setup/etc/antigravity-app.list) | Nivel 1 Setup | Definición del repositorio APT de Antigravity firmada por keyring dedicado. | `/etc/apt/sources.list.d/antigravity-app.list` (módulo `antigravity`) |
| [`apt-no-recommends.conf`](../../setup/etc/apt-no-recommends.conf) | Nivel 1 Setup | Política APT que desactiva la instalación automática de paquetes recomendados y sugeridos para mantener el sistema mínimo. | `/etc/apt/apt.conf.d/99no-recommends` |
| [`brave-browser-release.list`](../../setup/etc/brave-browser-release.list) | Nivel 1 Setup | Definición del repositorio APT oficial de Brave Browser. | `/etc/apt/sources.list.d/brave-browser-release.list` |
| [`dell-kbd-backlight-timeout.service`](../../setup/etc/dell-kbd-backlight-timeout.service) | Nivel 1 Setup | Servicio systemd condicional (solo hardware Dell) que fija el timeout de retroiluminación del teclado en `sysfs`. | `/etc/systemd/system/dell-kbd-backlight-timeout.service` |
| [`docker-daemon.json`](../../setup/etc/docker-daemon.json) | Nivel 1 Setup | Configuración del demonio Docker (ubicación `data-root` en `/home/docker`, driver de logs y límites). | `/etc/docker/daemon.json` (módulo `docker`) |
| [`fsck-silent.conf`](../../setup/etc/fsck-silent.conf) | Nivel 1 Setup | Drop-in systemd que silencia la salida estándar de `systemd-fsck` durante el arranque limpio. | `/etc/systemd/system/systemd-fsck@.service.d/silent.conf` y `/etc/systemd/system/systemd-fsck-root.service.d/silent.conf` |
| [`microsoft-prod.list`](../../setup/etc/microsoft-prod.list) | Nivel 1 Setup | Definición del repositorio APT oficial de Microsoft para .NET SDK. | `/etc/apt/sources.list.d/microsoft-prod.list` (módulo `dotnet`) |
| [`sources.list`](../../setup/etc/sources.list) | Nivel 1 Setup | Fuentes APT base de Debian (`main`, `contrib`, `non-free`, `non-free-firmware`). | `/etc/apt/sources.list` |
| [`ssh-hardening.conf`](../../setup/etc/ssh-hardening.conf) | Nivel 1 Setup | Endurecimiento de OpenSSH: autenticación por clave pública, prohibición de `root`, lista blanca `AllowUsers` y límites de intentos. | `/etc/ssh/sshd_config.d/99-hardening.conf` |
| [`sysctl-optimization.conf`](../../setup/etc/sysctl-optimization.conf) | Nivel 1 Setup | Parámetros de kernel (`vm.swappiness`, cachés VFS, inotify, red y memoria) orientados a estaciones de trabajo de escritorio. | `/etc/sysctl.d/99-sysctl-optimization.conf` |
| [`system.conf`](../../setup/etc/system.conf) | Nivel 1 Setup | Ajustes globales del gestor `systemd` (timeouts reducidos de detención de unidades para apagado rápido). | `/etc/systemd/system.conf` |
| [`tlp.conf`](../../setup/etc/tlp.conf) | Nivel 1 Setup | Archivo maestro base de TLP que delega las políticas específicas a los drop-ins de `/etc/tlp.d/`. | `/etc/tlp.conf` |

#### Subdirectorios de `setup/etc/`

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`earlyoom`](../../setup/etc/default/earlyoom) | Nivel 1 Setup | Umbrales de memoria RAM/Swap y argumentos del demonio `earlyoom` para evitar congelamientos por agotamiento de memoria. | `/etc/default/earlyoom` |
| [`10-system.cfg`](../../setup/etc/grub.d/10-system.cfg) | Nivel 1 Setup | Drop-in GRUB con parámetros base de kernel del sistema. | `/etc/default/grub.d/10-system.cfg` |
| [`50-grub-theme.cfg`](../../setup/etc/grub.d/50-grub-theme.cfg) | Nivel 1 Setup | Drop-in GRUB que apunta al tema visual `apple-dark` y fija resolución gráfica del cargador. | `/etc/default/grub.d/50-grub-theme.cfg` |
| [`99-clean-boot.cfg`](../../setup/etc/grub.d/99-clean-boot.cfg) | Nivel 1 Setup | Drop-in GRUB que configura arranque silencioso (`quiet`, `loglevel`, supresión de mensajes de consola sin Plymouth). | `/etc/default/grub.d/99-clean-boot.cfg` |
| [`10-theme.conf`](../../setup/etc/sddm.conf.d/10-theme.conf) | Nivel 1 Setup | Drop-in SDDM que activa `sddm-astronaut-theme` y el tema de cursor unificado. | `/etc/sddm.conf.d/10-theme.conf` |
| [`20-wayland.conf`](../../setup/etc/sddm.conf.d/20-wayland.conf) | Nivel 1 Setup | Drop-in SDDM que configura el servidor de visualización Wayland del greeter. | `/etc/sddm.conf.d/20-wayland.conf` |
| [`30-general.conf`](../../setup/etc/sddm.conf.d/30-general.conf) | Nivel 1 Setup | Drop-in SDDM de parámetros generales (teclado numérico, entorno de sesión y comportamiento base). | `/etc/sddm.conf.d/30-general.conf` |
| [`40-users.conf`](../../setup/etc/sddm.conf.d/40-users.conf) | Nivel 1 Setup | Drop-in SDDM que delimita rangos de UID visibles en la pantalla de inicio de sesión. | `/etc/sddm.conf.d/40-users.conf` |
| [`10-base.conf`](../../setup/etc/tlp.d/10-base.conf) | Nivel 1 Setup | Políticas universales de ahorro de energía TLP para todas las laptops (CPU, PCIe, USB, Wi-Fi y disco). | `/etc/tlp.d/10-base.conf` |
| [`99-jorge-terciaria.conf`](../../setup/etc/tlp.d/99-jorge-terciaria.conf) | Nivel 1 Setup | Override TLP específico para el hardware de `jorge-terciaria` (umbrales de carga de batería y gestión térmica). | `/etc/tlp.d/99-jorge-terciaria.conf` |

### 4.4 Gestión de GPU AMD (`setup/amdgpu/`)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`91-amdgpu-powersave.rules`](../../setup/amdgpu/91-amdgpu-powersave.rules) | Nivel 1 Setup | Regla udev que aplica permisos y dispara el perfil energético de `amdgpu` ante eventos del subsistema DRM/energía. | `/etc/udev/rules.d/91-amdgpu-powersave.rules` |
| [`amdgpu-performance`](../../setup/amdgpu/amdgpu-performance) | Nivel 1 Setup / Script | Script para cambiar el nivel DPM en `sysfs` a modo `auto`/rendimiento; desplegado tanto a nivel sistema como en espacio de usuario. | `/usr/local/sbin/amdgpu-performance` y `~/.local/bin/gpu-performance` |
| [`amdgpu-powersave`](../../setup/amdgpu/amdgpu-powersave) | Nivel 1 Setup / Script | Script para fijar el nivel DPM en `sysfs` a modo `low` de bajo consumo; desplegado en sistema y usuario. | `/usr/local/sbin/amdgpu-powersave` y `~/.local/bin/gpu-powersave` |
| [`amdgpu-powersave.service`](../../setup/amdgpu/amdgpu-powersave.service) | Nivel 1 Setup | Servicio systemd que aplica el perfil de ahorro de energía de la GPU AMD automáticamente durante el arranque. | `/etc/systemd/system/amdgpu-powersave.service` |

### 4.5 Llaves Criptográficas APT (`setup/keyrings/`)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`antigravity-repo-key.gpg`](../../setup/keyrings/antigravity-repo-key.gpg) | Nivel 1 Setup / Asset | Llave GPG pública para verificar firmas del repositorio APT de Antigravity. | `/etc/apt/keyrings/antigravity-repo-key.gpg` (módulo `antigravity`) |
| [`brave-browser-archive-keyring.gpg`](../../setup/keyrings/brave-browser-archive-keyring.gpg) | Nivel 1 Setup / Asset | Llave GPG pública para verificar firmas del repositorio APT de Brave Browser. | `/usr/share/keyrings/brave-browser-archive-keyring.gpg` |
| [`microsoft-prod.gpg`](../../setup/keyrings/microsoft-prod.gpg) | Nivel 1 Setup / Asset | Llave GPG pública para verificar firmas del repositorio APT oficial de Microsoft (.NET). | `/usr/share/keyrings/microsoft-prod.gpg` (módulo `dotnet`) |

### 4.6 Recursos de SDDM (`setup/sddm/`)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`astronaut.conf`](../../setup/sddm/astronaut.conf) | Nivel 1 Setup | Configuración adaptativa del tema `sddm-astronaut-theme` (paleta, tipografía, posición del formulario y escalado multi-pantalla). | `/usr/share/sddm/themes/sddm-astronaut-theme/Themes/astronaut.conf` |
| [`Fondo_de_Bloqueo.png`](../../setup/sddm/Fondo_de_Bloqueo.png) | Asset | Imagen de fondo oficial de la pantalla de inicio de sesión SDDM. | `/usr/share/sddm/themes/sddm-astronaut-theme/Backgrounds/Fondo_de_Bloqueo.png` |

### 4.7 Tema de Arranque GRUB (`setup/themes/apple-dark/`)

| Archivo / Grupo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`theme.txt`](../../setup/themes/apple-dark/theme.txt) | Nivel 1 Setup | Definición declarativa del layout, colores, fuentes y geometría del menú gráfico de GRUB. | `/boot/grub/themes/apple-dark/theme.txt` |
| [`font.pf2`](../../setup/themes/apple-dark/font.pf2) | Asset | Fuente bitmap compilada en formato GRUB PF2 utilizada en el menú de arranque. | `/boot/grub/themes/apple-dark/font.pf2` |
| [`background.png`](../../setup/themes/apple-dark/background.png) | Asset | Fondo oscuro del menú de arranque GRUB. | `/boot/grub/themes/apple-dark/background.png` |
| [`logo.png`](../../setup/themes/apple-dark/logo.png) | Asset | Emblema principal mostrado sobre el selector de entradas de GRUB. | `/boot/grub/themes/apple-dark/logo.png` |
| [`select_c.png`](../../setup/themes/apple-dark/select_c.png), [`select_e.png`](../../setup/themes/apple-dark/select_e.png), [`select_w.png`](../../setup/themes/apple-dark/select_w.png) | Asset | Tres piezas de recuadro (centro, borde este y borde oeste) para resaltar la entrada seleccionada en GRUB. | `/boot/grub/themes/apple-dark/select_{c,e,w}.png` |
| [`icons/`](../../setup/themes/apple-dark/icons/) (73 archivos `.png`) | Asset | Conjunto completo de 73 iconos PNG de distribuciones Linux, sistemas operativos, firmware UEFI y acciones de energía (`debian.png`, `linux.png`, `windows.png`, `windows11.png`, `nixos.png`, `arch.png`, `ubuntu.png`, `efi.png`, `recovery.png`, `memtest.png`, `restart.png`, `shutdown.png`, etc.) asociados automáticamente a las clases de entrada de GRUB. | `/boot/grub/themes/apple-dark/icons/*.png` |

---

## 5. Configuraciones y Scripts de Espacio de Usuario (`raw_configs/`)

Todos los archivos bajo `raw_configs/` son consumidos de forma inmutable por Home Manager (`modules/*.nix`), ya sea mediante enlaces simbólicos directos al `/nix/store/` o mediante sustitución de plantillas (`@PLACEHOLDER@`) en tiempo de evaluación.

### 5.1 Raíz de `raw_configs/` (3 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`brave-flags.conf`](../../raw_configs/brave-flags.conf) | Raw Config | Flags base de aceleración GPU, Ozone Wayland y renderizado para navegadores Chromium/Brave (complementado con `browserScale` y `extraBrowserFlags` por host). | `~/.config/brave-flags.conf`, `~/.config/brave-browser-flags.conf`, `~/.config/chromium-flags.conf` |
| [`electron-flags.conf`](../../raw_configs/electron-flags.conf) | Raw Config | Flags Ozone/Wayland base aplicados a aplicaciones basadas en Electron (parametrizados en `modules/apps.nix` con `--force-device-scale-factor=<browserScale>` cuando `browserScale != "1"`). | `~/.config/electron-flags.conf` |
| [`mimeapps.list`](../../raw_configs/mimeapps.list) | Raw Config | Asociaciones XDG de tipos MIME a aplicaciones predeterminadas (navegador, visor PDF Sioyek, PCManFM-Qt, VLC, imv). | `~/.config/mimeapps.list` |

### 5.2 Fastfetch (`raw_configs/fastfetch/` — 1 archivo)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`config.jsonc`](../../raw_configs/fastfetch/config.jsonc) | Raw Config | Configuración de módulos, formato y paleta monocromática de información del sistema para `fastfetch`. | `~/.config/fastfetch/config.jsonc` |

### 5.3 Hyprland y Ecosistema de Sesión (`raw_configs/hypr/` — 23 archivos)

#### Archivos en la raíz de `raw_configs/hypr/` (12 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`hyprland.conf`](../../raw_configs/hypr/hyprland.conf) | Raw Config | Configuración principal del compositor Hyprland: carga `monitors.conf`, `host-env.conf`, `performance.conf`, `userprefs.conf`, `keybindings.conf`, `windowrules.conf`, `windowrules-opacity.conf` y servicios de inicio (`exec-once`). | `~/.config/hypr/hyprland.conf` |
| [`hypridle.conf`](../../raw_configs/hypr/hypridle.conf) | Raw Config | Reglas de inactividad del sistema (atenuación de pantalla, bloqueo con `hyprlock`, apagado DPMS y suspensión). | `~/.config/hypr/hypridle.conf` |
| [`hyprlock.conf`](../../raw_configs/hypr/hyprlock.conf) | Raw Config | Diseño de la pantalla de bloqueo nativa Wayland (fondo, desenfoque, campo de contraseña y reloj). | `~/.config/hypr/hyprlock.conf` |
| [`hyprpaper.conf`](../../raw_configs/hypr/hyprpaper.conf) | Raw Config | Precarga y asignación de fondo de pantalla mediante `hyprpaper`. | `~/.config/hypr/hyprpaper.conf` |
| [`keybindings.conf`](../../raw_configs/hypr/keybindings.conf) | Raw Config | Mapa completo de atajos de teclado de Hyprland (lanzadores, ventanas, workspaces, multimedia, capturas, mosaicos y sesión). | `~/.config/hypr/keybindings.conf` |
| [`userprefs.conf`](../../raw_configs/hypr/userprefs.conf) | Raw Config | Plantilla de preferencias de entrada y estética (layout de teclado, sensibilidad de touchpad, bordes, redondeo y `LOCALE_ARCHIVE`) interpolada por host. | `~/.config/hypr/userprefs.conf` |
| [`windowrules.conf`](../../raw_configs/hypr/windowrules.conf) | Raw Config | Reglas estructurales de ventanas (diálogos flotantes, centrado, fijado, picture-in-picture y comportamiento por clase). | `~/.config/hypr/windowrules.conf` |
| [`windowrules-opacity.conf`](../../raw_configs/hypr/windowrules-opacity.conf) | Raw Config | Reglas de transparencia por aplicación; en hosts con `performanceProfile = "low"` es sustituido por un archivo vacío sin alpha blending. | `~/.config/hypr/windowrules-opacity.conf` |
| [`start_waybar.sh`](../../raw_configs/hypr/start_waybar.sh) | Raw Config / Script | Plantilla de arranque y recarga limpia de Waybar inyectando `LOCALE_ARCHIVE` del store de Nix. | `~/.config/hypr/start_waybar.sh` |
| [`toggle_sunset.sh`](../../raw_configs/hypr/toggle_sunset.sh) | Raw Config / Script | Alterna el estado del servicio de filtro de luz azul `wlsunset` mediante `systemctl --user`. | `~/.config/hypr/toggle_sunset.sh` |
| [`wallpaper.png`](../../raw_configs/hypr/wallpaper.png) | Asset | Fondo de pantalla activo referenciado por `hyprpaper` y `hyprlock`. | `~/.config/hypr/wallpaper.png` |
| [`wallpaper_real.png`](../../raw_configs/hypr/wallpaper_real.png) | Asset | Imagen fuente de fondo de pantalla en resolución completa. | `~/.config/hypr/wallpaper_real.png` |

#### Scripts de Hyprland (`raw_configs/hypr/scripts/` — 11 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`brightnesscontrol.sh`](../../raw_configs/hypr/scripts/brightnesscontrol.sh) | Raw Config / Script | Controla el brillo de pantalla mediante `brightnessctl` con retroalimentación visual. | `~/.config/hypr/scripts/brightnesscontrol.sh` |
| [`change_wallpaper.sh`](../../raw_configs/hypr/scripts/change_wallpaper.sh) | Raw Config / Script | Rota o selecciona fondos de pantalla y actualiza `hyprpaper` dinámicamente. | `~/.config/hypr/scripts/change_wallpaper.sh` |
| [`cliphist-rofi.sh`](../../raw_configs/hypr/scripts/cliphist-rofi.sh) | Raw Config / Script | Selector interactivo del historial del portapapeles integrando `cliphist`, `rofi` y `wl-copy`. | `~/.config/hypr/scripts/cliphist-rofi.sh` |
| [`emoji-picker.sh`](../../raw_configs/hypr/scripts/emoji-picker.sh) | Raw Config / Script | Selector de emojis mediante `rofi` con copia directa al portapapeles Wayland (`wl-copy`). | `~/.config/hypr/scripts/emoji-picker.sh` |
| [`glyph-picker.sh`](../../raw_configs/hypr/scripts/glyph-picker.sh) | Raw Config / Script | Selector de glifos Nerd Font mediante `rofi` y `wl-copy`. | `~/.config/hypr/scripts/glyph-picker.sh` |
| [`keybinds_hint.sh`](../../raw_configs/hypr/scripts/keybinds_hint.sh) | Raw Config / Script | Lanza el visor interactivo de atajos de Hyprland en `rofi` invocando `hint-hyprland.py`. | `~/.config/hypr/scripts/keybinds_hint.sh` |
| [`keyboardswitch.sh`](../../raw_configs/hypr/scripts/keyboardswitch.sh) | Raw Config / Script | Alterna la distribución de teclado activa en Hyprland vía `hyprctl` y emite notificación. | `~/.config/hypr/scripts/keyboardswitch.sh` |
| [`logoutlaunch.sh`](../../raw_configs/hypr/scripts/logoutlaunch.sh) | Raw Config / Script | Calcula márgenes adaptativos y lanza el menú de sesión `wlogout`. | `~/.config/hypr/scripts/logoutlaunch.sh` |
| [`screenshot.sh`](../../raw_configs/hypr/scripts/screenshot.sh) | Raw Config / Script | Orquestador nativo de capturas Wayland (`grim` + `slurp` + `swappy` + `wl-copy`) para pantalla completa, región y ventana activa. | `~/.config/hypr/scripts/screenshot.sh` y `~/.local/bin/screenshot` |
| [`volumecontrol.sh`](../../raw_configs/hypr/scripts/volumecontrol.sh) | Raw Config / Script | Controla volumen y silencio de salida/entrada de audio sobre PipeWire (`wpctl` / WirePlumber). | `~/.config/hypr/scripts/volumecontrol.sh` |
| [`hint-hyprland.py`](../../raw_configs/hypr/scripts/keybinds/hint-hyprland.py) | Raw Config / Script | Parser Python que inspecciona los keybindings activos de Hyprland y los formatea para búsqueda en `rofi`. | `~/.config/hypr/scripts/keybinds/hint-hyprland.py` |

### 5.4 Hyprshell (`raw_configs/hyprshell/` — 2 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`config.toml`](../../raw_configs/hyprshell/config.toml) | Raw Config | Configuración del demonio selector de ventanas `Alt+Tab` (`hyprshell`). | `~/.config/hyprshell/config.toml` |
| [`styles.css`](../../raw_configs/hyprshell/styles.css) | Raw Config | Hoja de estilos GTK de `hyprshell` parametrizada con `@HYPRSHELL_FONT_SIZE@`. | `~/.config/hyprshell/styles.css` |

### 5.5 LSD (`raw_configs/lsd/` — 3 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`colors.yaml`](../../raw_configs/lsd/colors.yaml) | Raw Config | Paleta de colores personalizada para listados de archivos con `lsd`. | `~/.config/lsd/colors.yaml` |
| [`config.yaml`](../../raw_configs/lsd/config.yaml) | Raw Config | Opciones predeterminadas de formato, ordenamiento, bloques y permisos de `lsd`. | `~/.config/lsd/config.yaml` |
| [`icons.yaml`](../../raw_configs/lsd/icons.yaml) | Raw Config | Mapeo de glifos Nerd Font por extensión y nombre de archivo en `lsd`. | `~/.config/lsd/icons.yaml` |

### 5.6 Neovim (`raw_configs/nvim/` — 18 archivos)

#### Núcleo y Lockfile (2 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`init.lua`](../../raw_configs/nvim/init.lua) | Raw Config | Punto de entrada de Neovim: carga opciones, atajos, autocmds e inicializa `lazy.nvim`. | `~/.config/nvim/init.lua` |
| [`lazy-lock.json`](../../raw_configs/nvim/lazy-lock.json) | Raw Config | Archivo de bloqueo de commits exactos de todos los plugins gestionados por `lazy.nvim`. | `~/.config/nvim/lazy-lock.json` |

#### Configuración Base (`raw_configs/nvim/lua/config/` — 4 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`autocmds.lua`](../../raw_configs/nvim/lua/config/autocmds.lua) | Raw Config | Autocomandos de Neovim (resaltado al copiar, recarga de buffers, limpieza de espacios y hooks por tipo de archivo). | `~/.config/nvim/lua/config/autocmds.lua` |
| [`keymaps.lua`](../../raw_configs/nvim/lua/config/keymaps.lua) | Raw Config | Atajos de teclado personalizados del editor (navegación, buffers, ventanas, búsqueda y utilidades). | `~/.config/nvim/lua/config/keymaps.lua` |
| [`lazy.lua`](../../raw_configs/nvim/lua/config/lazy.lua) | Raw Config | Bootstrap y configuración del gestor de plugins `lazy.nvim` (importación de `lua/plugins/` y políticas de rendimiento). | `~/.config/nvim/lua/config/lazy.lua` |
| [`options.lua`](../../raw_configs/nvim/lua/config/options.lua) | Raw Config | Opciones globales del editor (indentación, numeración relativa, portapapeles del sistema, búsqueda y rendimiento). | `~/.config/nvim/lua/config/options.lua` |

#### Especificaciones de Plugins (`raw_configs/nvim/lua/plugins/` — 12 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`ai.lua`](../../raw_configs/nvim/lua/plugins/ai.lua) | Raw Config | Integración de asistencia IA en Neovim (`supermaven` y `codecompanion`). | `~/.config/nvim/lua/plugins/ai.lua` |
| [`completion.lua`](../../raw_configs/nvim/lua/plugins/completion.lua) | Raw Config | Motor de autocompletado de alta velocidad `blink.cmp` y snippets. | `~/.config/nvim/lua/plugins/completion.lua` |
| [`dadbod.lua`](../../raw_configs/nvim/lua/plugins/dadbod.lua) | Raw Config | Cliente SQL integrado (`vim-dadbod` / `vim-dadbod-ui`) con conexiones externas vía variables de entorno. | `~/.config/nvim/lua/plugins/dadbod.lua` |
| [`dap.lua`](../../raw_configs/nvim/lua/plugins/dap.lua) | Raw Config | Configuración de Debug Adapter Protocol (`nvim-dap` y UI de depuración). | `~/.config/nvim/lua/plugins/dap.lua` |
| [`editor.lua`](../../raw_configs/nvim/lua/plugins/editor.lua) | Raw Config | Herramientas de productividad en edición (pares automáticos, comentarios, surround, multi-cursor/movimiento). | `~/.config/nvim/lua/plugins/editor.lua` |
| [`formatting.lua`](../../raw_configs/nvim/lua/plugins/formatting.lua) | Raw Config | Formateo determinista (`conform.nvim`) y linting asíncrono (`nvim-lint`). | `~/.config/nvim/lua/plugins/formatting.lua` |
| [`git.lua`](../../raw_configs/nvim/lua/plugins/git.lua) | Raw Config | Integración Git en editor (`gitsigns.nvim` y lanzamiento de `lazygit`). | `~/.config/nvim/lua/plugins/git.lua` |
| [`lsp.lua`](../../raw_configs/nvim/lua/plugins/lsp.lua) | Raw Config | Servidores Language Server Protocol para Python, JS/TS/React/Next/NestJS, C#/.NET y stack DevSecOps. | `~/.config/nvim/lua/plugins/lsp.lua` |
| [`navigation.lua`](../../raw_configs/nvim/lua/plugins/navigation.lua) | Raw Config | Exploración de archivos, búsqueda difusa y navegación rápida en el árbol del proyecto. | `~/.config/nvim/lua/plugins/navigation.lua` |
| [`testing.lua`](../../raw_configs/nvim/lua/plugins/testing.lua) | Raw Config | Ejecutor interactivo de pruebas unitarias integrado en Neovim. | `~/.config/nvim/lua/plugins/testing.lua` |
| [`treesitter.lua`](../../raw_configs/nvim/lua/plugins/treesitter.lua) | Raw Config | Gramáticas `nvim-treesitter` para resaltado sintáctico y objetos de texto del stack completo. | `~/.config/nvim/lua/plugins/treesitter.lua` |
| [`ui.lua`](../../raw_configs/nvim/lua/plugins/ui.lua) | Raw Config | Esquema de color, línea de estado, barra de buffers, notificaciones y estética general de Neovim. | `~/.config/nvim/lua/plugins/ui.lua` |

### 5.7 Gestor de Archivos y Temas Qt (`pcmanfm-qt/`, `qt5ct/`, `qt6ct/` — 3 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`settings.conf`](../../raw_configs/pcmanfm-qt/settings.conf) | Raw Config | Configuración de PCManFM-Qt: restringe miniaturas a almacenamiento local, desactiva sondeos de red y enlaza Alacritty y `lxqt-archiver`. | `~/.config/pcmanfm-qt/default/settings.conf` |
| [`qt5ct.conf`](../../raw_configs/qt5ct/qt5ct.conf) | Raw Config | Plantilla de estilo Fusion oscuro, iconos y tipografía (`@FONT_SIZE@`) para aplicaciones Qt5. | `~/.config/qt5ct/qt5ct.conf` |
| [`qt6ct.conf`](../../raw_configs/qt6ct/qt6ct.conf) | Raw Config | Plantilla de estilo Fusion oscuro, iconos y tipografía (`@FONT_SIZE@`) para aplicaciones Qt6. | `~/.config/qt6ct/qt6ct.conf` |

### 5.8 Sincronización en la Nube (`raw_configs/rclone/` — 2 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`syncro-filters.txt`](../../raw_configs/rclone/syncro-filters.txt) | Raw Config | Reglas de exclusión de archivos temporales y conflictos multiplataforma (Obsidian, Windows, Android) para `syncro`. | `~/.config/rclone/syncro-filters.txt` |
| [`syncro-targets.conf`](../../raw_configs/rclone/syncro-targets.conf) | Raw Config | Manifiesto declarativo de directorios locales y remotos gestionados por el script `syncro`. | `~/.config/rclone/syncro-targets.conf` |

### 5.9 Lanzador Rofi (`raw_configs/rofi/` — 4 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`books.rasi`](../../raw_configs/rofi/books.rasi) | Raw Config | Plantilla fullscreen para el selector de libros PDF (`selector-libros.sh`) parametrizada por host (`@ROFI_BOOKS_*@`). | `~/.config/rofi/books.rasi` |
| [`config.rasi`](../../raw_configs/rofi/config.rasi) | Raw Config | Plantilla principal de Rofi parametrizada por host (`@ROFI_FONT@`, `@ROFI_WIDTH@`, `@ROFI_HEIGHT@`). | `~/.config/rofi/config.rasi` |
| [`launcher.rasi`](../../raw_configs/rofi/launcher.rasi) | Raw Config | Plantilla de cuadrícula fullscreen para el lanzador de aplicaciones (`@ROFI_LAUNCHER_*@`). | `~/.config/rofi/launcher.rasi` |
| [`theme.rasi`](../../raw_configs/rofi/theme.rasi) | Raw Config | Paleta de colores base de Rofi con fondo adaptado al perfil de rendimiento (`@ROFI_MAIN_BG@`). | `~/.config/rofi/theme.rasi` |

### 5.10 Scripts de Espacio de Usuario (`raw_configs/scripts/` — 9 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`check-kbd-backlight-boot.sh`](../../raw_configs/scripts/check-kbd-backlight-boot.sh) | Raw Config / Script | Verifica el estado inicial de la retroiluminación del teclado al arrancar la sesión. | `~/.local/bin/check-kbd-backlight-boot.sh` |
| [`hypr-rotate`](../../raw_configs/scripts/hypr-rotate) | Raw Config / Script | Rota dinámicamente la orientación del monitor activo en Hyprland (`normal`, `90`, `180`, `270`). | `~/.local/bin/hypr-rotate` |
| [`hypr-window-mosaic.sh`](../../raw_configs/scripts/hypr-window-mosaic.sh) | Raw Config / Script | Organiza ventanas del workspace activo en mosaico mediante comandos IPC de `hyprctl`. | `~/.local/bin/hypr-window-mosaic.sh` |
| [`lockscreen-splash.sh`](../../raw_configs/scripts/lockscreen-splash.sh) | Raw Config / Script | Genera texto dinámico o mensaje informativo para la pantalla de bloqueo `hyprlock`. | `~/.local/bin/lockscreen-splash.sh` |
| [`selector-libros.sh`](../../raw_configs/scripts/selector-libros.sh) | Raw Config / Script | Indexa la biblioteca de documentos PDF, presenta selector en Rofi (`books.rasi`) y abre la selección en Sioyek. | `~/.local/bin/selector-libros.sh` |
| [`set-kbd-backlight-half.sh`](../../raw_configs/scripts/set-kbd-backlight-half.sh) | Raw Config / Script | Fija la retroiluminación del teclado Dell al 50% al iniciar sesión gráfica (invocado por `kbd-backlight.service`). | `~/.local/bin/set-kbd-backlight-half.sh` |
| [`sioyek`](../../raw_configs/scripts/sioyek) | Raw Config / Script | Wrapper sincronizador de caché para Sioyek que previene cierres por `SIGSEGV` al reabrir PDFs modificados externamente. | `~/.local/bin/sioyek` |
| [`ssh-ctl`](../../raw_configs/scripts/ssh-ctl) | Raw Config / Script | Utilidad CLI (`on`, `off`, `disable`, `toggle`, `status`) para gestionar rápidamente el servicio local `sshd`. | `~/.local/bin/ssh-ctl` |
| [`vpn-ctl`](../../raw_configs/scripts/vpn-ctl) | Raw Config / Script | Utilidad CLI (`status [--ip]`, `on`, `off`, `toggle`, `enable`, `disable`, `import`, `waybar`) para gestionar el túnel WireGuard `wg0` y alimentar Waybar. | `~/.local/bin/vpn-ctl` |
| [`syncro`](../../raw_configs/scripts/syncro) | Raw Config / Script | Gestor de sincronización bidireccional/respaldo sobre `rclone` gobernado por `syncro-targets.conf` y `syncro-filters.txt`. | `~/.local/bin/syncro` |

### 5.11 Visor PDF Sioyek (`raw_configs/sioyek/` — 2 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`keys_user.config`](../../raw_configs/sioyek/keys_user.config) | Raw Config | Mapa de atajos de teclado personalizados estilo Vim para lectura y anotación en Sioyek. | `~/.config/sioyek/keys_user.config` |
| [`prefs_user.config`](../../raw_configs/sioyek/prefs_user.config) | Raw Config | Preferencias visuales, modo oscuro, zoom y comportamiento de renderizado de Sioyek. | `~/.config/sioyek/prefs_user.config` |

### 5.12 Prompt Starship (`raw_configs/starship/` — 1 archivo)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`starship.toml`](../../raw_configs/starship/starship.toml) | Raw Config | Configuración del prompt minimalista Starship (directorio, estado Git, entornos Nix/Python/Node/Rust y tiempos de ejecución). | `~/.config/starship.toml` |

### 5.13 Notificaciones y OSD (`swaync/` y `swayosd/` — 3 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`config.json`](../../raw_configs/swaync/config.json) | Raw Config | Plantilla JSON del Centro de Control SwayNC parametrizada por host (`@SWAYNC_WIDTH@`, `@SWAYNC_HEIGHT@`, `@SWAYNC_NOTIFICATION_WIDTH@`, `@SWAYNC_ICON_SIZE@`). | `~/.config/swaync/config.json` |
| [`style.css`](../../raw_configs/swaync/style.css) | Raw Config | Plantilla CSS de SwayNC parametrizada por host (`@SWAYNC_TITLE_SIZE@`, `@SWAYNC_SUMMARY_SIZE@`, `@SWAYNC_BODY_SIZE@`). | `~/.config/swaync/style.css` |
| [`style.css`](../../raw_configs/swayosd/style.css) | Raw Config | Plantilla CSS de la píldora OSD de volumen y brillo (`@SWAYOSD_FONT_SIZE@`, `@SWAYOSD_PADDING@`). | `~/.config/swayosd/style.css` |

### 5.14 Barra de Estado Waybar (`raw_configs/waybar/` — 4 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`config_vertical.json`](../../raw_configs/waybar/config_vertical.json) | Raw Config | Perfil alternativo de disposición vertical para Waybar. | `~/.config/waybar/config_vertical.json` |
| [`modules.json`](../../raw_configs/waybar/modules.json) | Raw Config | Definición centralizada de módulos de Waybar (workspaces, reloj, MPRIS, red, Bluetooth, SwayNC, audio, batería y sesión), incluida por `config.json`. | `~/.config/waybar/modules.json` |
| [`style.css`](../../raw_configs/waybar/style.css) | Raw Config | Plantilla de estilos estructurales de Waybar parametrizada con `@WAYBAR_FONT_SIZE@`. | `~/.config/waybar/style.css` |
| [`theme.css`](../../raw_configs/waybar/theme.css) | Raw Config | Plantilla de variables de color de Waybar con transparencia adaptada al perfil de rendimiento (`@WAYBAR_BAR_BG@`). | `~/.config/waybar/theme.css` |

### 5.15 Menú de Sesión Wlogout (`raw_configs/wlogout/` — 16 archivos)

| Archivo / Grupo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`layout_1`](../../raw_configs/wlogout/layout_1) | Raw Config | Definición de acciones y atajos del menú de sesión (perfil horizontal/estándar: bloquear, cerrar sesión, suspender, hibernar, apagar, reiniciar). | `~/.config/wlogout/layout_1` |
| [`layout_2`](../../raw_configs/wlogout/layout_2) | Raw Config | Definición alternativa de acciones del menú de sesión para pantallas compactas o secundarias. | `~/.config/wlogout/layout_2` |
| [`style_1.css`](../../raw_configs/wlogout/style_1.css) | Raw Config | Hoja de estilos GTK asociada a `layout_1`. | `~/.config/wlogout/style_1.css` |
| [`style_2.css`](../../raw_configs/wlogout/style_2.css) | Raw Config | Hoja de estilos GTK asociada a `layout_2`. | `~/.config/wlogout/style_2.css` |
| [`icons/`](../../raw_configs/wlogout/icons/) (12 archivos `.png`) | Asset | Seis pares de iconos PNG en variantes oscura y clara (`{hibernate,lock,logout,reboot,shutdown,suspend}_{black,white}.png`) utilizados en estado normal y hover de los botones de `wlogout`. | `~/.config/wlogout/icons/*.png` |

### 5.16 Portales XDG y Navegador Yazi (`xdg-desktop-portal/`, `yazi/` — 3 archivos)

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`portals.conf`](../../raw_configs/xdg-desktop-portal/portals.conf) | Raw Config | Enrutamiento de interfaces XDG Desktop Portal (`hyprland` para capturas/screencast y `gtk` para diálogos de archivos y esquema de color). | `~/.config/xdg-desktop-portal/portals.conf` |
| [`theme.toml`](../../raw_configs/yazi/theme.toml) | Raw Config | Paleta visual monocromática y estilos de iconos del gestor de archivos en terminal Yazi. | `~/.config/yazi/theme.toml` |
| [`yazi.toml`](../../raw_configs/yazi/yazi.toml) | Raw Config | Configuración de comportamiento, vista previa y openers de Yazi. | `~/.config/yazi/yazi.toml` |

---

## 6. Biblioteca Documental (`docs/`)

Documentación técnica estructurada bajo estándar Docs-as-Code con taxonomía jerárquica numérica modular (`00-indice-general.md` + 5 carpetas temáticas `01-` a `05-` con 14 documentos). Todos los documentos residen exclusivamente en el repositorio.

| Archivo | Capa / Tipo | Responsabilidad Técnica | Destino en el Sistema Desplegado |
| :--- | :--- | :--- | :--- |
| [`00-indice-general.md`](../00-indice-general.md) | Docs | Catálogo maestro e índice navegable de toda la biblioteca documental. | Solo repositorio |
| [`01-arquitectura-e-inventario/01-arquitectura-sistema.md`](01-arquitectura-sistema.md) | Docs | Modelo híbrido en 3 capas (Debian + Nix Flakes Home Manager Standalone + Flatpak), evaluación hermética, CI y aislamiento FUSE/VFS. | Solo repositorio |
| [`01-arquitectura-e-inventario/02-inventario-laptops.md`](02-inventario-laptops.md) | Docs | Inventario técnico de hardware (`jorge-terciaria`, `jorge-secundaria` y `example`), pantallas, touchpads, workspaces y `system.conf`. | Solo repositorio |
| [`01-arquitectura-e-inventario/03-inventario-archivos-repositorio.md`](03-inventario-archivos-repositorio.md) | Docs | Este documento: inventario exhaustivo archivo por archivo del 100% del repositorio y su mapeo de despliegue. | Solo repositorio |
| [`02-sistema-base-y-hardware/01-provisionamiento-base.md`](../02-sistema-base-y-hardware/01-provisionamiento-base.md) | Docs | Especificación del aprovisionamiento Nivel 1 (`setup/instalar.sh`, 9 módulos opcionales, `aplicar-grub-sddm.sh`, SSH/UFW, swap, TLP, GRUB y SDDM). | Solo repositorio |
| [`02-sistema-base-y-hardware/02-gestion-gpu-amdgpu.md`](../02-sistema-base-y-hardware/02-gestion-gpu-amdgpu.md) | Docs | Gestión energética DPM en `sysfs` para GPUs AMD, reglas udev, binarios `gpu-*` y estrategia híbrida Intel UHD 620 / AMD `D3cold`. | Solo repositorio |
| [`02-sistema-base-y-hardware/03-gestion-energetica-y-estabilidad.md`](../02-sistema-base-y-hardware/03-gestion-energetica-y-estabilidad.md) | Docs | Gestión energética modular (TLP), parámetros de kernel (`sysctl`), swap defensivo, `earlyoom` y políticas de higiene de servicios `systemd` en Capa 1. | Solo repositorio |
| [`03-escritorio-wayland-y-diseno/01-diseno-y-escalado.md`](../03-escritorio-wayland-y-diseno/01-diseno-y-escalado.md) | Docs | Contrato `mySystem` (32 opciones), perfiles visuales (`low`/`balanced`/`full`), escalado sin remuestreo en Wayland e higiene GTK4/Qt5CT/Qt6CT. | Solo repositorio |
| [`03-escritorio-wayland-y-diseno/02-compositor-hyprland-y-sesion.md`](../03-escritorio-wayland-y-diseno/02-compositor-hyprland-y-sesion.md) | Docs | Arquitectura de sesión Wayland bajo Hyprland, orden de carga, parametrización por host, reglas de ventanas, inactividad/bloqueo, portales XDG y unidades `systemd --user`. | Solo repositorio |
| [`03-escritorio-wayland-y-diseno/03-referencia-atajos.md`](../03-escritorio-wayland-y-diseno/03-referencia-atajos.md) | Docs | Referencia categorizada de todos los atajos de teclado configurados en Hyprland y Hyprshell. | Solo repositorio |
| [`04-desarrollo-shell-y-cli/01-entorno-neovim.md`](../04-desarrollo-shell-y-cli/01-entorno-neovim.md) | Docs | Arquitectura modular de los 18 archivos Lua de Neovim (`init.lua`, `lazy.nvim` con lockfile mutable, 14 servidores LSP nativos, DAP, Neotest, IA y colisiones). | Solo repositorio |
| [`04-desarrollo-shell-y-cli/02-entorno-shell-cli-y-devsecops.md`](../04-desarrollo-shell-y-cli/02-entorno-shell-cli-y-devsecops.md) | Docs | Configuración declarativa del entorno shell (Zsh, Starship, Tmux, Git/Delta, FZF, Zoxide, Bat, Direnv), utilidades CLI/GUI y toolchain DevSecOps. | Solo repositorio |
| [`05-operaciones-y-automatizacion/01-ecosistema-scripts.md`](../05-operaciones-y-automatizacion/01-ecosistema-scripts.md) | Docs | Documentación de scripts propios (`syncro`, `hypr-rotate`, `ssh-ctl`, `vpn-ctl`, `selector-libros.sh`, wrappers declarativos, `./switch` y 13 scripts de Hyprland). | Solo repositorio |
| [`05-operaciones-y-automatizacion/02-runbooks-operaciones.md`](../05-operaciones-y-automatizacion/02-runbooks-operaciones.md) | Docs | Procedimientos operativos estándar (SOP): instalación desde cero, alta de hosts, GitOps, Rclone OAuth, Wine/e-Sword, KVM y rescate SSH. | Solo repositorio |
| [`05-operaciones-y-automatizacion/03-pipeline-documental-academico.md`](../05-operaciones-y-automatizacion/03-pipeline-documental-academico.md) | Docs | Flujo bicanal de producción académica (APA 7 vía `python-docx` y documentos técnicos vía `typst`) e integración con Obsidian. | Solo repositorio |

---

## 7. Resumen Cuantitativo del Repositorio

Recuento exacto verificado contra el árbol real del repositorio (excluyendo `.git/`), incluyendo la biblioteca documental modular completa (`docs/00-indice-general.md` + 5 carpetas temáticas):

| Directorio de Primer Nivel | Cantidad de Archivos | Desglose Principal |
| :--- | :---: | :--- |
| `(raíz)` | 8 | `flake.nix`, `flake.lock`, `user.nix`, `home.nix`, `switch`, `README.md`, `LICENSE`, `.gitignore` |
| `.agents/` | 3 | `AGENTS.md`, `memory.md`, `skills/desktop-iac/SKILL.md` |
| `.github/` | 1 | `workflows/ci.yml` |
| `docs/` | 15 | `00-indice-general.md` + `01-arquitectura-e-inventario` (3), `02-sistema-base-y-hardware` (3), `03-escritorio-wayland-y-diseno` (3), `04-desarrollo-shell-y-cli` (2), `05-operaciones-y-automatizacion` (3) |
| `hosts/` | 9 | 3 perfiles (`example`, `jorge-secundaria`, `jorge-terciaria`) x 3 archivos (`default.nix`, `monitors.conf`, `system.conf`) |
| `modules/` | 5 | `apps.nix`, `desktop.nix`, `scripts.nix`, `shell.nix`, `style.nix` |
| `raw_configs/` | 97 | Raíz (3), `fastfetch` (1), `hypr` (23), `hyprshell` (2), `lsd` (3), `nvim` (18), `pcmanfm-qt` (1), `qt5ct` (1), `qt6ct` (1), `rclone` (2), `rofi` (4), `scripts` (9), `sioyek` (2), `starship` (1), `swaync` (2), `swayosd` (1), `waybar` (4), `wlogout` (16), `xdg-desktop-portal` (1), `yazi` (2) |
| `setup/` | 121 | Raíz (2), `amdgpu` (4), `etc` (22: raíz 12 + `default` 1 + `grub.d` 3 + `sddm.conf.d` 4 + `tlp.d` 2), `keyrings` (3), `modules` (8), `sddm` (2), `themes/apple-dark` (80: raíz 7 + `icons` 73) |
| **Total del Repositorio** | **259** | **100% del árbol versionado fuera de `.git/`** |

---

## 8. Navegación

* **[Volver al Catálogo Maestro de Documentación](../00-indice-general.md)**
* **[Volver al README principal](../../README.md)**
