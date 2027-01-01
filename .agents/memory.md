# Memoria Técnica de Infraestructura — Laptops de Trabajo

## 1. Identificación de Equipos y Contexto de Hardware

* **`jorge-terciaria` (Laptop Terciaria — Lectura, Estudio y Multimedia):**
  * Pantalla: Panel interno `eDP-1` a 1920x1080 (1080p nativo).
  * Escala: Estándar (11pt GTK/Qt6/DConf, Waybar 13px, cursor macOS 24px vía `apple-cursor`).
  * Perfil térmico y visual: `performanceProfile = "low"` (cero blur, sombras ni animaciones costosas) y arquitectura TLP modular en drop-ins (`setup/etc/tlp.d/10-base.conf` universal + `setup/etc/tlp.d/99-jorge-terciaria.conf` específico del host: sin Turbo Boost en AC/BAT, EPP `balance_power`, `CPU_MAX_PERF` 70%/55%, Intel UHD 620 limitada a 850/600 MHz, Runtime PM `auto` excluyendo `ath10k_pci`, `PCIE_ASPM=default` y `WIFI_PWR=off` para QCA9377, `AHCI_RUNTIME_PM_ON_AC/BAT=on` para evitar suspensión de puertos SATA y pausas de 3–5 s al despertar discos, y discos por ID persistente con `DISK_SPINDOWN_TIMEOUT="0 0"` y `APM=192` en batería para el HDD `/home`).
  * Touchpad: Calibrado para respuesta ágil con `cursorSensitivity = "0.35"` y `scrollFactor = "0.27"`.
  * Gráficos: Híbrido Intel UHD 620 (VA-API H.264/VP9/HEVC) + AMD Radeon R7 M360 dedicada con `amdgpu-powersave`. La sesión gráfica y Brave están anclados a la iGPU Intel (`0000:00:02.0` / `8086:5917`) mediante `LIBVA_DRIVER_NAME=iHD`, `DRI_PRIME=0`, `VK_DRIVER_FILES=intel_icd.json`, `MESA_VK_DEVICE_SELECT=8086:5917!` y `--render-node-override=/dev/dri/by-path/pci-0000:00:02.0-render` en `hosts/jorge-terciaria/default.nix`, evitando que Chromium/Vulkan despierten la dGPU AMD de `D3cold`. **Restricción crítica de Aquamarine:** nunca usar `AQ_DRM_DEVICES` con rutas `/dev/dri/by-path/pci-0000:00:02.0-card` porque Aquamarine usa `:` como delimitador y aborta `CBackend::create()`; además la dGPU AMD carece de KMS y Aquamarine la omite automáticamente.
  * Virtualización (`ENABLE_KVM=1` en `hosts/jorge-terciaria/system.conf`): Stack KVM/QEMU + `libvirt` + `virt-manager` + `ovmf` en modo bajo demanda (`libvirtd.socket` y `virtlogd.socket` habilitados; `libvirtd.service` y `virtlogd.service` deshabilitados) con pool `default` en `/home/vms` (e ISOs en `/home/vms/iso`) y usuario `jorge` en grupos `kvm,libvirt`, gestionado por el módulo `setup/modules/kvm.sh`.

* **`jorge-secundaria` (Laptop Auxiliar / Dual Display):**
  * Pantallas:
    * Panel interno `eDP-1` a 1366x768 (768p nativo), posicionado en `1366x0` (derecha).
    * Monitor externo `HDMI-A-1` / `DP-1` a 1366x768, posicionado en `0x0` (izquierda).
  * Workaround físico: La pantalla interna de la laptop tiene una franja rota en su margen izquierdo, compensada mediante directiva de Hyprland (`monitor = eDP-1, addreserved, 0, 0, 228, 0`). En Rofi (`rofi-launcher` y `selector-libros.sh`), la compensación se aplica dinámicamente leyendo `reserved[0]` del monitor activo vía `hyprctl monitors -j` (`window { padding: 0px 0px 0px <reserved_left>px; }`), manteniendo centrados tanto `eDP-1` (+228px) como `HDMI-A-1` (+0px).
  * Workspaces: Intercalados en bloques de 2 (eDP-1: 1, 2, 5, 6, 9, 10; HDMI-A-1: 3, 4, 7, 8).
  * Escala y hardware: Compacta (9pt GTK/Qt/DConf, Waybar 11px, cursor macOS 20px vía `apple-cursor`, `browserScale = "0.8"` aplicado a Brave/Chromium y `electron-flags.conf`, `performanceProfile = "full"` acorde a Ryzen 8 hilos / 16 GB RAM, `backlightDevice = "amdgpu_bl0"` en SwayNC, `hyprActiveBorder = "rgba(ffffffc6)"`, `hyprRounding = 10`, SwayNC 300x620px, SwayOSD 11px, Hyprshell 11px).

---

## 2. Decisiones Arquitectónicas Fundamentales

1. **Desktop IaC Inmutable:**
   * Las configuraciones de usuario se generan en `/nix/store/` y se enlazan como symlinks de solo lectura.
   * La fuente de verdad es este repositorio Git.
2. **Modelo Híbrido Debian + Home Manager:**
   * Drivers Mesa, kernel y Hyprland base corren en Debian nativo para máxima aceleración 3D/Vulkan y cero problemas de ABI con librerías dinámicas (`radeonsi_dri.so`).
   * Home Manager opera en modo Standalone gestionando paquetes de usuario, servicios systemd de sesión y dotfiles.
   * **Restricción crítica `hyprshell` vs Hyprland (`trixie-backports`):** `hyprshell >= 4.10.11` exige `Hyprland >= 0.57.0` (soporte `eval` del config manager Lua) y falla al registrar keybinds sobre `Hyprland 0.55.2` de Debian. Mantener `flake.lock` en una revisión con `hyprshell 4.10.8` hasta que Debian backports actualice Hyprland a `>= 0.57.0`.
3. **Escala Nativa 1.0 vs Escalado Fraccional:**
   * Se prohíbe el escalado menor a 1.0 en Wayland por degradación tipográfica y remuestreo borroso.
   * La densidad visual se adapta mediante las opciones de tipografía y paddings en `mySystem` ([modules/style.nix](../modules/style.nix)).
4. **Seguridad, Estabilidad y Aislamiento de Almacenamiento:**
   * No se agregan usuarios al grupo secundario `input` por riesgo crítico de keylogging en Wayland. El acceso a periféricos lo gobierna `systemd-logind` / `seatd`.
   * El orquestador de Nivel 1 [setup/instalar.sh](../setup/instalar.sh) es estrictamente idempotente (`safe_copy` con `cmp -s` y backups en `/var/backups/dotfiles/`) y separa el **Núcleo Base Universal** (incluyendo `alacritty`, `sioyek`, `blueman`, `gnome-keyring`, `seahorse`, `vlc`, `imv`, `hyprpicker`, `poppler-utils`, `chafa`) de los **9 módulos opcionales** en `setup/modules/` (`steam`, `wine`, `kvm`, `docker`, `dotnet`, `pseint`, `antigravity`, `netsec`, `vpn`), gobernados declarativamente por `hosts/<hostname>/system.conf` (todos en `0` por defecto para PCs de pocos recursos) y sobreescribibles con `--with-<mod>`, `--without-<mod>`, `--only <mod>`, `--host <nombre>` y `--dry-run`.
   * **Cliente VPN WireGuard Multi-Host (`setup/modules/vpn.sh`, `vpn-ctl`, Waybar `custom/vpn`):** El módulo opcional `vpn` (`ENABLE_VPN=1` en `jorge-terciaria`, `0` por defecto en el resto) aprovisiona `wireguard-tools` y `openresolv` y crea `/etc/wireguard` (`0700`) sin versionar claves ni perfiles en Git y con arranque manual por defecto. El script declarativo `~/.local/bin/vpn-ctl` (`status [--ip]|on|off|toggle|enable|disable|import <conf>|waybar`) gestiona el túnel `wg0`, instala perfiles nuevos con `0600` destruyendo el archivo temporal con `shred -u` y alimenta el módulo `custom/vpn` de Waybar (solo visible cuando `wg0` está activa, señal `RTMIN+8`).
   * **Endurecimiento SSH con Acceso LAN Controlado y UFW Rate-Limited ([setup/etc/ssh-hardening.conf](../setup/etc/ssh-hardening.conf), `ssh-ctl`):** Desplegado en `/etc/ssh/sshd_config.d/99-hardening.conf`. Política global estricta (`PermitRootLogin no`, `PasswordAuthentication no`, `AuthenticationMethods publickey`, `AllowUsers jorge`, criptografía moderna) con bloque condicional `Match Address` limitado a loopback y RFC 1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) que permite llave pública o contraseña exclusivamente en red local. `setup/instalar.sh` aprovisiona `openssh-server` y `ufw`, valida `sshd -t`, habilita `ssh.service` y aplica `ufw limit` en `22/tcp` solo para RFC 1918 (agnóstico de interfaz). El script declarativo `~/.local/bin/ssh-ctl` (`on|off|disable|toggle|status`) permite apagar SSH al vuelo en Wi-Fi públicas manteniendo el rescate activo tras reinicio.
   * **Swap Defensiva en `/home/swapfile`:** Provisión automática de 8 GB de swap en `/home` si el sistema carece de intercambio activo, previniendo cierres por el OOM Killer.
   * **Desacoplamiento de Docker (`/home/docker`) y Socket Activation:** Configuración de `/etc/docker/daemon.json` con `"data-root": "/home/docker"` y rotación de logs (50 MB x 3) para erradicar la saturación de los 46 GB de la partición raíz `/`. Se aprovisionan `docker.io` y `docker-cli` en modo bajo demanda (`docker.socket` habilitado, `docker.service` y `containerd.service` deshabilitados al arranque) junto a `fstrim.timer` para SSD.
   * **Higiene de Servicios de Sistema y Sesión:** Se eliminan `nm-applet` y `blueman-applet` del arranque en `hyprland.conf` (Waybar gestiona red/Bluetooth sin bandeja), se evita duplicar `hyprpolkitagent` cuando corre como servicio systemd, se pasa CUPS a socket activation (`cups.socket` habilitado; `cups.service` y `cups-browsed.service` deshabilitados), se enmascaran los timers sin uso de XFS/RAID (`xfs_scrub_all.timer`, `mdcheck_start.timer`, `mdcheck_continue.timer`, `mdmonitor-oneshot.timer`) en `setup/instalar.sh` y se enmascaran declarativamente en `modules/desktop.nix` los servicios de usuario redundantes (`filter-chain.service`, `waybar.service`, `hyprpaper.service`, `hypridle.service`, `hyprsunset.service`, `obex.service`, `gcr-ssh-agent.service`, `gcr-ssh-agent.socket`). Se declaran también `xdg-terminals.list` (`Alacritty.desktop`) en `modules/apps.nix` y `~/.icons/default/index.theme` en `modules/style.nix` para paridad X11/XWayland. Retirados definitivamente `libinput-gestures` y el stack VOXD/Whisper/ydotool.
   * **Ecosistema .NET Oficial en Debian y Rust (`rustup`) en Nix:** .NET se delega a Debian mediante [setup/keyrings/microsoft-prod.gpg](../setup/keyrings/microsoft-prod.gpg), [setup/etc/microsoft-prod.list](../setup/etc/microsoft-prod.list) y `dotnet-sdk-10.0` junto a la base de compilación nativa (`build-essential`, `pkg-config`, `libssl-dev`). Rust se aprovisiona declarativamente mediante `rustup` en [modules/apps.nix](../modules/apps.nix) con `$HOME/.cargo/bin` en `home.sessionPath` ([home.nix](../home.nix)), permitiendo gestionar toolchains (`stable`, `clippy`, `rustfmt`, `rust-analyzer`, targets cross-compile) en `~/.rustup` sin modificar `~/.zshenv`.
   * **Detección Modular de Hardware:** Detección dinámica de fabricante Dell para el servicio de teclado y de GPU AMD para `amdgpu-powersave`, garantizando portabilidad limpia en laptops de cualquier marca.
5. **Separación de Herramientas Gráficas y Aceleración GPU (Alacritty, Zoom y Flatpak):**
   * Alacritty y Zoom se delegan al entorno nativo de Debian (`package = null` en Nix o paquete `.deb` en Debian).
   * Aplicaciones de escritorio complejas de terceros (como ZapZap / WhatsApp) se delegan a Flatpak (`flathub`), integradas con wrapper declarativo en `~/.local/bin/` gestionado por Home Manager.
   * Motivo: En Debian con Nix standalone (no NixOS), los paquetes con QtWebEngine/Chromium/OpenGL de Nixpkgs fallan por incompatibilidad ABI con el driver Mesa del host (`radeonsi_drv_video.so` enlazado a `libLLVM.so` de Debian). Flatpak empaqueta sus propios runtimes de Mesa desacoplados de las librerías dinámicas del host, garantizando aceleración completa sin errores de RHI o core dumps.
   * Replicación: `setup/instalar.sh` aprovisiona automáticamente `flatpak`, el remoto Flathub y `com.rtosta.zapzap` para paridad total en nuevas máquinas.
   * **Control de Instancia Única en ZapZap (*Raise or Launch*):** El wrapper en `~/.local/bin/zapzap` y su sobrescritura XDG `~/.local/share/applications/com.rtosta.zapzap.desktop` aplican el patrón *Raise or Launch* en Hyprland (`hyprctl dispatch focuswindow class:^(com\.rtosta\.zapzap|zapzap)$`). Esto erradica el inicio accidental de múltiples contenedores Flatpak en paralelo, evitando que los motores Chromium/QtWebEngine agoten la RAM física o mantengan núcleos de CPU en bucle.
   * **Defensa Activa Anti-Freeze del Sistema (`earlyoom`):** `setup/instalar.sh` aprovisiona el demonio `earlyoom` con configuración defensiva en `/etc/default/earlyoom` (`-m 5 -s 10`). Protege explícitamente la sesión Wayland (`Hyprland`, `sddm`, `systemd`, `pipewire`, `alacritty`) y prioriza la terminación selectiva de renderizadores web o aplicaciones pesadas desbocadas (`QtWebEngineProcess`, `DesktopEditors`), erradicando bloqueos de interfaz por *swap thrashing* antes de que el kernel pierda capacidad de respuesta.
   * **Sincronizador Preventivo de Sioyek (`~/.local/bin/sioyek`):** Sioyek omite comprobar `mtime` sobre PDFs sobreescritos en la misma ruta en `local.db` (desencadenando `SIGSEGV` al restaurar coordenadas de scroll huérfanas en MuPDF). Se implementa un sincronizador declarativo en `raw_configs/scripts/sioyek` enlazado a `~/.local/bin/sioyek` que invalida entradas obsoletas en $<2$ ms mediante Python y cede ejecución in-place vía `os.execv`.
6. **Arquitectura Estricta en 3 Niveles de Ejecución y Privilegios:**
   * **Nivel 1 (Sistema Base Debian .deb):** Componentes que exigen privilegios de root, módulos de kernel, reglas udev de hardware (`brightness-udev`), plugins de plataforma Qt nativos (`qt5ct`, `qt6ct` para `libqt5ct.so`/`libqt6ct.so` en apps Qt de Debian), aceleración directa GPU/Mesa, integración PAM (`sddm`, `hyprlock` mediante `/etc/pam.d/hyprlock`), almacenamiento de sistema/FUSE (`gvfs`, `gvfs-fuse`, `pcmanfm-qt`, `lxqt-archiver`), servidor PipeWire, aceleración nativa VA-API (`brave-browser`, `zoom`), paquetes oficiales vía APT (`antigravity-app` desde `setup/etc/antigravity-app.list` + `setup/keyrings/antigravity-repo-key.gpg`, `dotnet-sdk-10.0`) y suites standalone en `/opt/` (`antigravity-ide`, `agy`, `pseint`, `Obsidian`). `hyprlock` e `hypridle` se delegan exclusivamente a Debian para blindar la autenticación de desbloqueo. Se prohíbe duplicar en APT herramientas ya gestionadas por Home Manager en Nivel 2 (`sway-notification-center`, `pavucontrol`, `network-manager-gnome`, `brightnessctl`, `grim`, `slurp`, `wl-clipboard`, `cliphist`, `wlogout`, `pamixer`, `playerctl`, `libnotify-bin`, `ripgrep`, `fd-find`, `fzf`, `starship`, `zoxide`, `zsh-*`) o conservar software retirado (`flameshot`, `wofi`, `hyprsunset`, `plymouth`, `spice-vdagent`, `udiskie`, `gsimplecal`).
   * **Nivel 2 (Espacio de Usuario Declarativo Nix):** Herramientas CLI inmutables (`neovim`, `yazi`, `rclone`), linters/formatters, monitor `btop`, entorno visual de sesión (`waybar`, `rofi`, `swaync`) y dotfiles en `/nix/store/`. Waybar se genera declarativamente a través de la opción `mySystem.waybarConfig`, erradicando la duplicación de `config.json` en los hosts. `modules/apps.nix` oculta declarativamente en Rofi (`NoDisplay=true`) entradas secundarias de LibreOffice, utilidades redundantes del sistema (`winetricks`, `rofi`, `rofi-theme-selector`, `pcmanfm-qt-desktop-pref`, `qt5ct`, `qt6ct`, `nwg-look`, `org.freedesktop.IBus.Setup`) y apps CLI (`nvim`, `btop`, `yazi`). `modules/desktop.nix` provee un fallback `lib.mkDefault` para `hypr/monitors.conf` (`monitor = , preferred, auto, 1`) para nuevos hosts.
   * **Nivel 3 (Sandbox Gráfico Flatpak):** Aplicaciones de terceros desacopladas del ABI del host (`com.rtosta.zapzap`) para máxima estabilidad gráfica sin interferir con librerías del sistema.
7. **Escalabilidad Multi-Host, Reutilización Comunitaria y CI:**
   * `user.nix` centraliza la identidad personal (`username`, `homeDirectory`, `defaultHost`, `gitName`, `gitEmail`, `gitSigningKey`, `gitSignCommits`, `kbLayout`, `kbOptions`) y se inyecta vía `extraSpecialArgs` a `flake.nix`, `home.nix`, `modules/shell.nix` y `modules/desktop.nix`. `setup/instalar.sh` adapta `AllowUsers` en `/etc/ssh/sshd_config.d/99-hardening.conf` al usuario real.
   * `hosts/example/` provee una plantilla lista para copiar (`default.nix`, `monitors.conf`, `system.conf` ligero) y validada continuamente por `nix flake check .`.
   * `flake.nix` utiliza `builtins.readDir ./hosts` para auto-descubrir dinámicamente cualquier subdirectorio en `hosts/` y registrarlo como `<username>@<hostname>`, y mantiene un input/overlay dedicado (`nixpkgs-hyprshell` fijado en `3ec636362e1816bc2f0888fa0fa2c69f1bc9e504`) para retener `hyprshell 4.10.8` compatible con `Hyprland 0.55.2` de Debian sin bloquear futuras actualizaciones de `nixpkgs`.
   * El script wrapper `./switch` resuelve automáticamente `$(hostname)` y valida que el perfil exista en `hosts/`.
   * Pipeline de integración continua en `.github/workflows/ci.yml` ejecuta `nix flake check`, ShellCheck, validación AST Python y `setup/instalar.sh --dry-run` sobre todos los perfiles en `hosts/*/` en cada push a `main`.
8. **Gestión de Binarios CLI Autónomos en Nivel 1 (`/opt/agy/`):**
   * `agy` (binario monolítico con auto-updater) se despliega en el estándar Nivel 1 en `/opt/agy/agy` (partición raíz `/` en SSD) y se expone mediante `/usr/local/bin/agy`, junto a `/opt/antigravity-ide` (mientras `antigravity-app` se gestiona por APT en `/opt/Antigravity/`).
   * **Causa raíz:** Alojar un ejecutable de 258 MB en `~/.local/bin/` cuando `/home` reside en un HDD mecánico de 5400 RPM impone demoras de 5–12 segundos en el primer arranque en frío, mientras que `/nix/store/` (solo lectura) bloquea su auto-updater. Al residir en `/opt/agy/` sobre el SSD, el arranque en frío baja a < 0.5 s sin romper la separación `/` vs `/home`, y se actualiza mediante `sudo agy update`.

---

## 3. Comandos Operativos Habituales

* Aplicar cambios locales automáticamente resolviendo el host:
  ```bash
  ./switch
  ```
* Aplicar un host específico manualmente:
  ```bash
  ./switch jorge@jorge-terciaria
  ```
* Validar sintaxis estricta de todos los hosts antes de hacer commit:
  ```bash
  nix flake check .
  ```
* Limpieza y recolección de basura del Nix Store:
  ```bash
  nix-collect-garbage -d
  ```

---

## 4. Biblioteca de Estudio (`Super + L`)
* **Script:** `raw_configs/scripts/selector-libros.sh` enlazado a `~/.local/bin/selector-libros.sh`.
* **Pestañas Fijas + Drill-down:** 5 pestañas fijas (`Todos`, `Recientes`, `Libros`, `Cristianos`, `Categorías`) con navegación *drill-down* por subcarpetas en `Categorías`.
* **Escaneo:** Recursivo con `followlinks=True` y control anti-cíclico (`visited_dirs` con `realpath`) sobre `~/Documentos/Libros` y `~/Documentos/Libros cristianos`.
* **Tema Visual:** `raw_configs/rofi/books.rasi` enlazado a `~/.config/rofi/books.rasi` (Fullscreen WhiteSur-Dark a doble columna, botones píldora adaptativos sin truncamiento y navegación con `Tab` / `Shift+Tab`).
* **Filtros defensivos:** Poda automática de directorios ocultos (`.git`, `.obsidian`, cachés) y archivos ocultos (`.DS_Store`, temporales). Formatos: `.pdf`, `.epub`, `.djvu`. Detección nativa con `shutil.which`.

---

## 5. Gestión del Arranque y Display Manager (GRUB & SDDM)
* **Arquitectura 100% Drop-In en GRUB:**
  * Se mantiene `/etc/default/grub` con valores mínimos limpios para evitar prompts interactivos de `dpkg` en actualizaciones de paquetes.
  * Todas las políticas residen en `/etc/default/grub.d/`: `10-system.cfg` (políticas base y timeout), `20-resume.cfg` (swap física en disco resuelta dinámicamente y filtrando zram), `50-grub-theme.cfg` (tema Apple Dark y GFXMODE sin alterar timeout/recovery) y `99-clean-boot.cfg` (concatenación estricta de parámetros de kernel silencioso con `plymouth.enable=0` y omisión de `splash` para transición oscura directa a SDDM).
* **SDDM Modular y Adaptativo:**
  * Eliminación del `/etc/sddm.conf` monolítico. Uso estricto de drop-ins en `/etc/sddm.conf.d/` (`10-theme.conf`, `20-wayland.conf`, `30-general.conf`, `40-users.conf`).
  * `40-users.conf`: Filtra usuarios de sistema sin shell interactiva (`HideShells=/sbin/nologin,/usr/sbin/nologin,/bin/false,/usr/bin/false`) y establece `MaximumUid=29999` para erradicar la aparición de las cuentas de compilación `nixbld1..32` en el login.
  * Tema `sddm-astronaut-theme` parametrizado con `ScreenWidth=""` y `ScreenHeight=""` para cálculo responsivo en tiempo de ejecución a través del motor QML (`Screen.width` / `Screen.height`), garantizando soporte nativo para 1080p, 768p y monitores externos sin desalineación. Requiere los paquetes `qml6-module-qtquick-effects`, `qml6-module-qtmultimedia` y `qml6-module-qtquick-virtualkeyboard`.
  * Recursos del tema (`astronaut.conf` y `Fondo_de_Bloqueo.png`) centralizados en `setup/sddm/` para aprovisionamiento autosuficiente.

---

## 6. Sincronización y Aplicaciones Gráficas de Sesión
* **Protección de Directorios Vacíos en `syncro`:**
  * `rclone bisync` aborta por diseño ante carpetas locales vacías para evitar interpretar la falta de archivos locales como un borrado masivo en Google Drive.
  * En inicialización de nuevos targets o en laptops secundarias recién configuradas, el comando obligatorio es `syncro <alias> --resync`.
* **Zoom en Debian:**
  * Paquete `.deb` nativo para aceleración hardware.
  * Wrapper en `~/.local/bin/zoom` con patrón *Raise or Launch*: si no se pasan argumentos y ya existe ventana mapeada en Hyprland, la enfoca al instante (`hyprctl dispatch focuswindow class:^zoom$`); si se invoca con enlace de reunión (`zoommtg://`) o sin ventana, despacha limpiando variables de tema Qt (`QT_STYLE_OVERRIDE`, `QT_QPA_PLATFORMTHEME`, `QT_PLUGIN_PATH`).
  * Lanzador `Zoom.desktop` apunta a la ruta absoluta `${config.home.homeDirectory}/.local/bin/zoom %U` para blindar aperturas desde Rofi y navegadores web.
  * Asociación de Esquemas URL (MIME): Para que navegadores web (Brave/Chromium) y portales Wayland (`xdg-desktop-portal-gtk`) despachen enlaces de reunión (`zoommtg://...`, `zoomus://...`) directamente a Zoom sin arrojar diálogos de error "No hay aplicaciones disponibles", se declaran explícitamente los manejadores en `raw_configs/mimeapps.list` según el estándar XDG, sin requerir paquetes ni scripts adicionales.
  * Aceleración GPU habilitada en `~/.config/zoomus.conf` (`enableCefGpu=true` y `enablegpucomputeutilization=true`) para renderizado por hardware en CEF sin software rasterizer SwiftShader.
  * Reglas de ventanas en Hyprland: Zoom opera en mosaico estándar (`tile true`) exactamente igual que cualquier otro programa del sistema, garantizando que en `eDP-1` respete automáticamente la reserva de 228 píxeles de la franja rota sin quedar nunca oculto, y ocupe el espacio completo en `HDMI-A-1`. Diálogos emergentes de configuración permanecen en `float`.
* **Steam Nativo y Proton en Debian:**
  * Paquetes nativos Debian con soporte 32-bit (`mesa-vulkan-drivers:i386`, `libgl1-mesa-dri:i386`, `steam-devices` y `steam-installer`).
  * Wrapper declarativo en `~/.local/bin/steam` con guard defensivo `[ -x /usr/games/steam ]` (para equipos sin Steam instalado) que detecta dinámicamente `config.vdf` (rutas estándar XDG o retrocompatibles) y preconfigura idioma español (`registry.vdf`) y compatibilidad global con **Proton 9.0** (`SteamPlay = 1`, `EnableSteamDesktopPlay = 1`, `CompatToolMapping -> proton_9`).
  * Reglas de ventana en Hyprland para diálogos emergentes flotantes; el lanzador `steam.desktop` lo provee el paquete nativo únicamente cuando el módulo `steam` está instalado.
* **Wine 10 Multiarch y e-Sword 12.2.0 Aislado en Wayland Nativo (`~/.wine-esword`):**
  * Aprovisionado nativamente en Debian 13 (`wine`, `wine64`, `wine32:i386`, `winetricks`, `cabextract`) sin repositorios externos WineHQ.
  * Prefix dedicado virgen `WINEPREFIX=~/.wine-esword` (`WINEARCH=win32`) usando librerías nativas de Wine 10.0 (sin overrides legacy de `winetricks` que provocan bloqueos COM).
  * Wrapper declarativo en `~/.local/bin/esword` ([modules/scripts.nix](../modules/scripts.nix)) con patrón *Raise or Launch*, detección automática de ruta 32/64-bit, `env -u DISPLAY` obligatorio para forzar `winewayland.drv` nativo (`xwayland=False`, erradicando el bucle XWayland `recvmsg EAGAIN` en la pantalla de carga) y lanzador único `esword.desktop` para Rofi. Mantener tema por defecto (no cambiar skins `.cjstyles` bajo Wine).
* **Atajos de Lanzamiento Clave:**
  * **Segundo `Super` en `Ctrl` derecho:** `kb_options = ctrl:swap_rwin_rctl` en `raw_configs/hypr/userprefs.conf` asigna `Right Ctrl` a `Super_R` (`Mod4`) en todos los hosts sin afectar `Left Super`, `Left Ctrl` ni `AltGr` (esencial en `latam`).
  * `Super + A`: Antigravity IDE (`antigravity-ide`).
  * `Super + M`: Zoom (`zoom`).
  * `Super + O`: Obsidian (`obsidian`).
  * `Super + T`: Orca IDE (`orca-ide`).
  * `Super + P`: Entorno de pseudocódigo PSeInt (`wxpseint`).
* **Respaldo Git en Obsidian (`vida_de_jorge.git`):**
  * La bóveda `/home/jorge/Documentos/Vida de Jorge` (Linux) y `G:\Mi unidad\Documents\Vida de Jorge` (Windows) coexiste con Git (GitHub Privado) y Google Drive.
  * **Linux:** `syncro-filters.txt` excluye estrictamente `- .git/**` para que Google Drive no interfiera ni corrompa objetos locales de Git.
  * **Windows:** Se opera directamente sobre Google Drive Desktop (`G:\Mi unidad\Documents\Vida de Jorge`) sin requerir enlaces intermedios. Git se vincula vía HTTPS con Git Credential Manager (`https://github.com/JorgeDoicela/vida_de_jorge.git`).
  * La bóveda utiliza `.gitignore` local para excluir estrictamente `.obsidian/workspace*.json`, `.obsidian/workspace-mobile.json`, cachés, papelera `.trash/` y metadatos del SO (`desktop.ini`, `Thumbs.db`).

---

## 7. Entorno de Desarrollo y Neovim (Desktop IaC)
* **Gestión de Lockfile en Entornos Nix Inmutables:**
  * Dado que `~/.config/nvim` es un symlink de solo lectura hacia `/nix/store/`, el parámetro `lockfile` de `lazy.nvim` debe apuntar a una ruta mutable de usuario (`vim.fn.stdpath("data") .. "/lazy-lock.json"`). De lo contrario, cualquier sincronización o actualización de plugins arroja `Permiso denegado`.
* **Arquitectura LSP Nativa (Neovim 0.11+ / 0.12):**
  * Se descarta el framework legacy `require("lspconfig")[server].setup(...)` y se utiliza la API nativa `vim.lsp.config` y `vim.lsp.enable` junto al evento autocmd `LspAttach`.
  * Se prohíbe el uso de monkey-patches en `vim.notify` para ocultar avisos de deprecación.
* **Herramientas CLI Declarativas de Soporte:**
  * Linters, formatters y compiladores de parsers (`tree-sitter`, `ripgrep`, `fd`, `stylua`, `shfmt`, `shellcheck`, `ruff`) se declaran en `home.packages` dentro de `modules/apps.nix` para garantizar su presencia independiente del host o distribución subyacente.
* **GitHub CLI y Toolchain Terminal / DevSecOps Declarativo (`modules/shell.nix`, `modules/apps.nix`):**
  * `programs.gh` con `git_protocol = "ssh"`. La configuración estructural `~/.config/gh/config.yml` reside inmutable en `/nix/store/`, mientras que los tokens de autenticación (`hosts.yml` / keyring) se almacenan en el espacio mutable de usuario.
  * `programs.git` endurecido con firma criptográfica SSH nativa (`gpg.format = "ssh"`, `user.signingkey = "~/.ssh/id_ed25519_github.pub"`, `commit.gpgsign = true`, `tag.gpgsign = true`), `pull.rebase = true`, `fetch.prune = true`, `rerere.enabled = true`, `diff.algorithm = "histogram"`, y `programs.delta` como pager de diffs.
  * Productividad y DevSecOps 100% bajo demanda (cero demonios residentes): `programs.tmux` (prefijo `C-a`, modo `vi`, paleta monocromática Alacritty/Waybar), `programs.zoxide`, `programs.bat`, `programs.direnv` (`nix-direnv`), `lazygit`, `lazydocker`, `gitleaks`, `trivy`, `age` y `sops`.
* **Perfiles de Rendimiento Escalonado y Higiene GTK4/Qt6 (`modules/style.nix`, `modules/desktop.nix`, `modules/apps.nix`):**
  * `mySystem.performanceProfile` (`"low" | "balanced" | "full"`) genera declarativamente `~/.config/hypr/performance.conf` por host (`low` en `jorge-terciaria` para máxima autonomía y bajas temperaturas, `balanced` en `jorge-secundaria`, `full` disponible para equipos Ryzen 7 16 GB).
  * **Modo Matte Solid en perfil `low`:** Para evitar la degradación de contraste y el *alpha blending* innecesario cuando `blur = false`, el perfil `low` fuerza opacidad `1.0` real en Alacritty (`opacity = 1.0`, `blur = false`), omite las reglas de opacidad de `raw_configs/hypr/windowrules-opacity.conf`, eleva los fondos de Waybar (`0.96`) y Rofi (`0.95`), y define bordes diferenciados (`col.inactive_border = rgba(3a3a3cff)`, `hyprBorderSize = 2` y `hyprActiveBorder = "rgba(ffffffc6)"` en `jorge-terciaria` 1080p; `hyprBorderSize = 1` por defecto en 768p). Los perfiles `balanced` y `full` mantienen intactas sus reglas de opacidad y blur.
  * `gtk.gtk4.theme = null` erradica los errores de parseo CSS y advertencias de Libadwaita (`swaync`, `swayosd`, `hyprshell`), delegando el modo oscuro exclusivamente a `dconf` (`color-scheme = "prefer-dark"`).
  * `qt5ct.conf` y `qt6ct.conf` se parametrizan con `JetBrainsMono Nerd Font` y `config.mySystem.fontSize` para cohesión tipográfica total en `pcmanfm-qt` y aplicaciones Qt6.

---

## 8. Optimización FUSE de Google Drive y Rendimiento de Exploradores (Desktop IaC)
* **Aislamiento de Montaje FUSE en Subdirectorio XDG (`~/.local/share/gdrive` + Symlink `~/Drive`):**
  * Montar FUSE directamente en `$HOME/Drive` fuerza a GVFS (`gvfsudisks2volumemonitor.c`) a clasificarlo como un volumen de disco visible según su regla `g_str_has_prefix(path, home_dir)`. Esto provoca que en arranque en frío `update_mount()` dispare sondas síncronas a la API remota (`autorun.inf`, `bdmv`, `xdg_volume_info`), bloqueando `gvfs-udisks2-volume-monitor` en estado D del kernel y agotando el timeout de D-Bus de 25 segundos al abrir exploradores como Thunar.
  * Solución estándar: El montaje real se aloja en `%h/.local/share/gdrive` y se expone como symlink transparente en `%h/Drive`. La regla nativa de GVFS `g_strstr_len(mount_path, -1, "/.") != NULL` ignora de inmediato cualquier montaje en subdirectorios ocultos, erradicando los sondeos remotos y manteniendo el acceso idéntico para el usuario y scripts.
* **Precarga de Infraestructura de Discos del SO (Sin Demonios Residentes de Explorador):**
  * `gvfs-udisks2-volume-monitor.service` (daemon C ligero de ~2 MB) se vincula a `hyprland-session.target` en `modules/desktop.nix` para que el bus D-Bus esté listo en el login. El explorador gráfico (`pcmanfm-qt`, Qt6/Wayland nativo) permanece como aplicación bajo demanda sin demonios residentes y libera el 100% de la RAM al cerrarse.
* **Prevención de Bloqueos en `statfs` / GVFS (`rclone-gdrive`):**
  * Al montar Google Drive vía FUSE en `modules/apps.nix`, es mandatorio declarar `--vfs-disk-space-total-size 5T` y `--vfs-fast-fingerprint`.
  * Motivo: Sin esta bandera, `rclone` intercepta las llamadas al sistema `statfs()`/`statvfs()` de Linux y realiza una consulta HTTP síncrona a la API de Google Drive (`About.get`) para resolver la cuota libre. Declarar el tamaño estático emula la geometría en memoria local respondiendo en milisegundos sin llamadas de red.
* **Blindaje del Servicio FUSE y Resiliencia de Red:**
  * La unidad `rclone-gdrive.service` se acopla a `graphical-session.target` con `Type = "notify"` (systemd solo marca el servicio como `active` cuando FUSE está montado) y `ExecStartPre = "-/usr/bin/fusermount3 -u -z %h/.local/share/gdrive"` para limpiar montajes zombis tras cortes.
  * Parámetros innegociables de resiliencia: `--attr-timeout 10m` y `--dir-cache-time 72h` (eliminan consultas repetitivas de atributos a la API remota), `--poll-interval 1m`, `--daemon-timeout 5s` (límite estricto para que rclone nunca retenga peticiones del kernel en estado D si la red está en negociación), `--timeout 10s` y `--contimeout 5s` (previenen bloqueos prolongados ante caídas de red o rate-limits de Google Drive) y `--no-modtime`.
* **Desactivación de AutoMount en GVFS de Red (`setup/instalar.sh`):**
  * `/usr/share/gvfs/mounts/network.mount` y `/usr/share/gvfs/mounts/wsdd.mount` deben tener `AutoMount=false`. Para evitar que actualizaciones de paquetes de Debian (`apt upgrade` en `gvfs-backends`) sobreescriban esta política, se aplica `dpkg-divert` vinculando el archivo original a `.distrib`. Esto impide de forma permanente que GVFS intente sondear la LAN con mDNS/SMB o lanzar `wsdd` en diálogos de archivo GTK o exploradores, erradicando demoras síncronas de red.
* **Explorador Gráfico Declarativo Qt6/Wayland (`PCManFM-Qt`):**
  * Se erradica completamente el stack legacy de XFCE (`thunar`, `tumbler`, `xfconf`, `exo-utils`), liberando 153 MB de librerías heredadas (incluido WebKitGTK) y adoptando `pcmanfm-qt` + `lxqt-archiver` (portabilidad 1:1 entre Arch y Debian 13).
  * `raw_configs/pcmanfm-qt/settings.conf` enlazado declarativamente por Home Manager a `~/.config/pcmanfm-qt/default/settings.conf`: Fija `ThumbnailLocalFilesOnly=true`, `MaxThumbnailFileSize=2048`, `PlacesNetwork=false`, `MountOnStartup=false`, `Terminal=alacritty` (`F4`), `Archiver=lxqt-archiver`, `ShowMenuBar=false` y `PathBarButtons=true`.
  * Asociación MIME `inode/directory=pcmanfm-qt.desktop` declarada en `raw_configs/mimeapps.list`.
* **Stack Base del Sistema Operativo (`setup/instalar.sh`):**
  * Para réplica limpia en nuevas máquinas, `instalar.sh` aprovisiona obligatoriamente: `pcmanfm-qt`, `lxqt-archiver`, `gvfs`, `gvfs-backends`, `gvfs-fuse` (imprescindible para el puente GIO/FUSE) y `ffmpegthumbnailer`.
  * Habilita de forma idempotente `user_allow_other` en `/etc/fuse.conf` para desacoplamiento seguro de permisos entre demonios de usuario y el kernel.
