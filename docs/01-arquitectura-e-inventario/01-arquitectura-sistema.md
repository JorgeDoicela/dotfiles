# 01.1 — Arquitectura del Sistema (Desktop IaC)

## 1. Filosofía de Ingeniería: Desktop Infrastructure as Code (Desktop IaC)

Este repositorio aplica principios de infraestructura como código (**IaC**, **GitOps**, **Idempotencia** e **Inmutabilidad**) a la gestión de estaciones de trabajo personales (laptops).

El objetivo es prevenir el **desvío de configuración (*Configuration Drift*)**:
* Ningún cambio visual, de paquetes o de comportamiento se realiza mediante modificaciones manuales no reproducibles.
* La configuración completa reside en Git como fuente única de verdad (*Single Source of Truth*).
* Los archivos generados en el directorio de usuario (`~/.config/`, `~/.local/bin/`, etc.) son enlaces simbólicos de solo lectura que apuntan a entradas verificadas dentro del **Nix Store** (`/nix/store/`).

```mermaid
graph TD
    Repo["Repositorio Git ~/dotfiles"] -->|flake.nix, user.nix & home.nix| NixFlake["Evaluación Nix Flakes"]
    HostProfile["hosts/*"] -->|mySystem & monitores| NixFlake
    NixFlake -->|home-manager switch| NixStore["/nix/store/... (Inmutable)"]
    NixStore -->|Symlinks de solo lectura| HomeDir["Entorno de Usuario ~"]
    HomeDir --> Conf["~/.config/*"]
    HomeDir --> Bin["~/.local/bin/*"]
    HomeDir --> Themes["~/.local/share/themes & icons"]
```

---

## 2. Modelo Híbrido: Debian GNU/Linux + Nix Flakes Standalone

La arquitectura combina **Home Manager en modo Standalone sobre Debian GNU/Linux**, en lugar de emplear NixOS puro.

### Separación de Responsabilidades (*Separation of Concerns*)

| Capa | Administrador | Responsabilidad Técnica | Razón de Ingeniería |
| :--- | :--- | :--- | :--- |
| **Capa 1: Sistema Base** | Debian (`apt` + `/etc/`) | Kernel Linux, Firmware/DRM, controladores gráficos Mesa (AMDGPU/Intel), PipeWire, compositor Hyprland base, Display Manager SDDM (módulos Qt6), reglas udev de brillo (`brightness-udev`), plugins nativos Qt (`qt5ct`/`qt6ct`), autenticación PAM (`/etc/pam.d/hyprlock`), almacenamiento/FUSE (`gvfs`, `gvfs-fuse`, `pcmanfm-qt`, `lxqt-archiver`), TLP, aplicaciones base (`brave-browser`, `ffmpeg`) y 9 módulos opcionales por host en `setup/modules/` (`steam`, `wine`, `kvm`, `docker`, `dotnet`, `pseint`, `antigravity`, `netsec`, `vpn`). | Enlace nativo con librerías dinámicas del sistema (`radeonsi_dri.so`, `libEGL.so`), aceleración por hardware GPU sin wrappers ni desajustes de ABI, y gestión de autenticación PAM que requiere privilegios del sistema operativo base. |
| **Capa 2: Entorno Declarativo** | Nix Flakes + Home Manager | Herramientas CLI (Neovim, Yazi, Tmux, Zoxide, Bat, Direnv + nix-direnv, Delta, Lazygit, Lazydocker, Fastfetch, LSD, Rclone, Linters/Formatters, gestor Python `uv`, Node.js 22), toolchain DevSecOps (`gitleaks`, `trivy`, `age`, `sops`), Git con firma SSH, monitor `btop`, entorno visual de sesión (Waybar, Rofi, SwayNC, SwayOSD, Hyprshell), perfiles de rendimiento (`low` / `balanced` / `full`), temas GTK/Qt (`qt5ct`/`qt6ct`), cursores, fuentes, scripts en `~/.local/bin/` y dotfiles inmutables en `/nix/store/` (incluyendo `hyprlock.conf` e `hypridle.conf`). | Entorno reproducible, versionado, aislado de dependencias de Debian y con rollback directo mediante generaciones de Home Manager sin alterar el sistema operativo base. Evita instalar paquetes que colisionen con PAM del host. |
| **Capa 3: Aplicaciones GUI Aisladas** | Flatpak (`flathub`) | Clientes de mensajería (ZapZap / WhatsApp), multimedia y aplicaciones de terceros con interfaces web o QtWebEngine complejas. | Provee runtimes y drivers Mesa autocontenidos que operan directamente sobre el subsistema DRM del kernel, evitando conflictos de ABI al ejecutar aplicaciones gráficas pesadas dentro de Nix Standalone sobre Debian. |

### Ventajas técnicas en laptops de producción
1. **Estabilidad Gráfica en Wayland:** El compositor Wayland (Hyprland) y los navegadores (Brave/Chromium) se comunican directamente con el subsistema gráfico del kernel y Mesa sin desajustes de versiones de controladores.
2. **Portabilidad Multi-Distribución:** Si una laptop futura utiliza Arch Linux, Fedora u otra distribución, la capa de usuario de Nix se despliega con la misma lógica declarativa.

### Gestión de Binarios CLI Autónomos en Nivel 1 (`agy`)
El binario autónomo `agy` (~258 MB, con actualizador integrado) sigue el estándar FHS de Nivel 1 al igual que `antigravity-app` (`/opt/Antigravity/`) y `antigravity-ide`:
* **Ubicación en SSD (`/opt/agy/agy`):** Expuesto globalmente mediante enlace simbólico en `/usr/local/bin/agy` y excluido de `/nix/store/` para no bloquear su mecanismo de actualización.
* **Causa Raíz Técnica:** En máquinas con `/` en SSD y `/home` en HDD mecánico de 5400 RPM, alojar un ejecutable monolítico de 258 MB en `$HOME/.local/bin/` provoca lecturas en frío de 5 a 12 segundos. Mantenerlo en `/opt/agy/` respeta la separación `/` vs `/home`, reduce las lecturas en frío a menos de 0.5 s sobre el SSD y permite actualizarlo con `sudo agy update`.

---

## 3. Nix Flakes y Home Manager

La arquitectura se sustenta en dos herramientas complementarias con responsabilidades separadas:

### Nix Flakes (Capa de Reproducibilidad e Integridad)
* **Bloqueo Criptográfico de Dependencias:** A través de [flake.lock](../../flake.lock), fija las revisiones y hashes exactos de `nixpkgs` (`nixos-unstable`) y `home-manager`. Todos los equipos evalúan las mismas versiones de paquetes sin deriva temporal.
* **Evaluación Hermética:** Las evaluaciones no dependen de variables de entorno globales del sistema ni de canales imperativos (`nix-channel`).
* **Entradas y Salidas Estructuradas:** Expone formalmente `homeConfigurations` para cada perfil de host descubierto en `hosts/`.

### Home Manager (Capa de Gestión del Entorno de Usuario)
* **Orquestación de `$HOME`:** Compila las expresiones Nix en `/nix/store/` y crea los enlaces simbólicos de solo lectura hacia `~/.config/`, `~/.local/share/` y `~/.local/bin/`.
* **Servicios de Usuario Systemd:** Gestiona daemons de usuario como `swaync`, `swayosd`, `wlsunset` y `hyprshell` vinculados a `graphical-session.target`.
* **Inyección de Variables de Sesión:** Exporta de manera declarativa variables de Wayland (`XDG_SESSION_TYPE`, `GTK_THEME`, `XCURSOR_SIZE`, etc.) sin editar manualmente `.bashrc` o `/etc/environment`.
* **Aislamiento Multi-Host:** Inyecta los parámetros de hardware específicos de cada perfil (`hosts/*/`) sobre la base común compartida ([home.nix](../../home.nix)).

---

## 4. Estructura del Repositorio y Flujo de Evaluación de Nix

El punto de entrada declarativo es [flake.nix](../../flake.nix), acompañado por los archivos raíz de identidad, bloqueo, validación y control de versiones:

1. **Archivos Raíz del Repositorio:**
   * [flake.nix](../../flake.nix): Declara `inputs` (`nixpkgs` en `nixos-unstable` y `home-manager` siguiendo `nixpkgs`) y genera `homeConfigurations` para `x86_64-linux` con `config.allowUnfree = true`.
   * [flake.lock](../../flake.lock): Archivo de bloqueo criptográfico que fija los commits y hashes SHA-256 exactos de `nixpkgs` (`nixos-unstable`) y `home-manager`.
   * [user.nix](../../user.nix): Archivo único de identidad y preferencias personales (`username`, `homeDirectory`, `defaultHost`, `gitName`, `gitEmail`, `gitSigningKey`, `gitSignCommits`, `kbLayout`, `kbOptions`), importado en [flake.nix](../../flake.nix) e inyectado en todos los módulos mediante `extraSpecialArgs = { inherit userConfig; }`.
   * [home.nix](../../home.nix): Punto de composición principal que importa los módulos de `modules/`.
   * [switch](../../switch): Script operativo que resuelve `$(hostname)`, verifica la existencia del perfil en `hosts/` y ejecuta `home-manager switch --flake .#<username>@<hostname>`.
   * [.gitignore](../../.gitignore): Excluye artefactos temporales de evaluación (`result`, `result-*`), respaldos de migración y archivos locales no versionables.
   * [LICENSE](../../LICENSE): Licencia MIT del repositorio.
2. **Auto-descubrimiento de Hosts (`hosts/`):**
   * [flake.nix](../../flake.nix) escanea `./hosts/` mediante `builtins.readDir`, filtrando directorios que contengan `default.nix`, y genera automáticamente `"${userConfig.username}@<hostname>"` más el alias `"${userConfig.username}"` apuntando a `userConfig.defaultHost`.
   * Perfiles presentes:
     * [hosts/jorge-terciaria/](../../hosts/jorge-terciaria/): Laptop terciaria (`1080p`, perfil `low`, iGPU Intel aislada).
     * [hosts/jorge-secundaria/](../../hosts/jorge-secundaria/): Laptop secundaria (`768p`, dual monitor, perfil `balanced`).
     * [hosts/example/](../../hosts/example/): Perfil plantilla validado continuamente en CI como base para incorporar nuevos equipos.
3. **Módulos Declarativos (`modules/`):**
   * [modules/style.nix](../../modules/style.nix): Motor de temas, fuentes y 32 opciones tipadas bajo `options.mySystem`.
   * [modules/desktop.nix](../../modules/desktop.nix): Componentes de escritorio, servicios de usuario systemd, Hyprland, Waybar, Rofi, SwayNC, SwayOSD, Hyprshell y wlogout.
   * [modules/apps.nix](../../modules/apps.nix): Terminal Alacritty tipado, navegadores, flags de aceleración, Rclone y utilidades.
   * [modules/shell.nix](../../modules/shell.nix): Zsh, Starship, Tmux, FZF, Git con firma SSH y utilidades DevSecOps.
   * [modules/scripts.nix](../../modules/scripts.nix): Enlace declarativo de ejecutables a `~/.local/bin/`.
4. **Validación Continua ([.github/workflows/ci.yml](../../.github/workflows/ci.yml)):**
   * Se ejecuta en cada `push` y `pull_request` hacia `main` con dos jobs independientes en `ubuntu-latest`:
     * **`check-flake`:** Instala Nix con Flakes habilitados y ejecuta `nix flake check .` para validar sintaxis y evaluación completa del flake.
     * **`lint-scripts`:** Recorre scripts shell (`*.sh`, `*/scripts/*`, `switch`) validando sintaxis con `bash -n` y análisis estático con `shellcheck -S warning`; verifica el árbol sintáctico Python mediante `ast.parse` sobre `raw_configs/scripts/sioyek` y `raw_configs/scripts/selector-libros.sh`; y ejecuta `bash ./setup/instalar.sh --host example --dry-run` contra el perfil plantilla.

---

## 5. Subsistema de Archivos, VFS y Aislamiento FUSE

La exploración de archivos y el montaje de unidades virtuales combinan Debian y Home Manager bajo un diseño defensivo para evitar bloqueos en la interfaz gráfica:

```mermaid
graph TD
    PCManFM["PCManFM-Qt (Qt6 / Wayland)"] -->|Miniaturas locales <= 2 MB| LocalThumb["libfm-qt (ThumbnailLocalFilesOnly=true)"]
    PCManFM -->|I/O Local| Ext4["Almacenamiento Local (SSD / Ext4)"]
    PCManFM -->|Acceso a ~/Drive| FUSE["Kernel VFS / FUSE (/etc/fuse.conf)"]
    FUSE -->|Lectura con Caché VFS| Rclone["Rclone Daemon (rclone-gdrive.service)"]
    Rclone -->|HTTPS con Timeout estricto| GDrive["Google Drive (Cloud)"]
```

### Principios de Aislamiento
1. **Políticas Inmutables en PCManFM-Qt ([raw_configs/pcmanfm-qt/settings.conf](../../raw_configs/pcmanfm-qt/settings.conf)):**
   * Enlazado declarativamente por Home Manager a `~/.config/pcmanfm-qt/default/settings.conf`.
   * Fija `ThumbnailLocalFilesOnly=true` y `MaxThumbnailFileSize=2048` (2 MB) para impedir que `libfm-qt` descargue archivos a través de FUSE al generar previsualizaciones.
   * Fija `PlacesNetwork=false` y `MountOnStartup=false` para evitar sondeos de red y demoras en el arranque en frío.
   * Configura `Terminal=alacritty` (`F4`), `Archiver=lxqt-archiver`, vista dividida (`F3`), barra de rutas con botones (`PathBarButtons=true`), ocultación de barra de menú (`ShowMenuBar=false`) y tema oscuro coherente vía `qt6ct` (`Tela-circle-dark` + `Fusion`).
2. **Resiliencia en el Montaje FUSE de Rclone ([modules/apps.nix](../../modules/apps.nix)):**
   * Vinculado a `graphical-session.target`.
   * Banderas aplicadas: `--attr-timeout 10m` y `--dir-cache-time 72h` (reducen llamadas remotas `stat()` reteniendo metadatos en memoria), `--poll-interval 1m` (notificaciones asíncronas de cambios), `--vfs-disk-space-total-size 5T` (emulación estática de espacio que evita congelamiento en `statfs()`), `--daemon-timeout 5s` (evita que rclone retenga peticiones del kernel en estado D durante negociación de red), `--timeout 10s`, `--contimeout 5s` y `--no-modtime`.
3. **Aislamiento FUSE contra Sondeos de Discos GVFS ([modules/apps.nix](../../modules/apps.nix)):**
   * El sistema FUSE se monta en `~/.local/share/gdrive` y se expone mediante enlace simbólico en `~/Drive`.
   * Motivo técnico: La regla de GVFS (`g_strstr_len(mount_path, -1, "/.") != NULL`) ignora montajes en subdirectorios ocultos. Esto impide que `gvfs-udisks2-volume-monitor` lo trate como unidad extraíble y envíe sondeos síncronos (`autorun.inf`, `bdmv`, `xdg_volume_info`) al abrir diálogos de archivos en frío, evitando el timeout de 25 segundos de D-Bus.
4. **Desactivación Persistente de AutoMount en GVFS de Red ([setup/instalar.sh](../../setup/instalar.sh)):**
   * Se fija `AutoMount=false` en `/usr/share/gvfs/mounts/network.mount` y `/usr/share/gvfs/mounts/wsdd.mount`, protegidos mediante `dpkg-divert` frente a actualizaciones de `apt`.
   * Motivo técnico: Por defecto Debian habilita el sondeo automático de red local (mDNS, SMB y WSDD), lo cual induce bloqueos de 20 a 25 segundos en los diálogos de archivos GTK (navegadores, Obsidian, etc.). El desvío con `dpkg-divert` preserva la configuración tras actualizaciones de paquetes.

---

## 6. Resolución Declarativa de Tipos MIME y Protocolos URL

El despacho de enlaces web y protocolos personalizados (`zoommtg://`, `zoomus://`, `whatsapp://`, `mailto://`) se gobierna mediante la especificación **FreeDesktop XDG MIME**:

1. **Preferencia Primaria Declarativa ([raw_configs/mimeapps.list](../../raw_configs/mimeapps.list)):**
   * Enlazado a `~/.config/mimeapps.list` por Home Manager.
   * GLib/GIO y los portales Wayland (`xdg-desktop-portal-gtk` vía OpenURI) consultan primero este archivo. Al definir los mapeos explícitos:
     ```ini
     [Default Applications]
     x-scheme-handler/zoommtg=Zoom.desktop
     x-scheme-handler/zoomus=Zoom.desktop
     x-scheme-handler/whatsapp=com.rtosta.zapzap.desktop
     ```
   * Se evita depender de reconstrucciones manuales de `mimeinfo.cache`, resolviendo los lanzadores directamente sin cuadros de error de aplicaciones no disponibles.

---

## 7. Ciclo de Vida de Seguridad y Gestión Criptográfica de Parches

La mitigación de vulnerabilidades en runtimes y herramientas de usuario utiliza el modelo determinista de **Nix Flakes**:

1. **Bloqueo Inmutable de Versiones ([flake.lock](../../flake.lock)):**
   * Cada herramienta del entorno de desarrollo (Node.js, Neovim, linters, compiladores) está fijada a una revisión y hash SHA-256 exactos.
2. **Actualización Selectiva de Vulnerabilidades:**
   * Ante avisos de seguridad críticos (por ejemplo, `CVE-2026-111497` en el decodificador Brotli de Node.js 22.x), la remediación se ejecuta actualizando el input de Nixpkgs (`nix flake update nixpkgs`).
   * Nix descarga la versión parcheada (`v22.23.4`) desde la caché binaria oficial (`cache.nixos.org`), reemplazando el runtime en `/nix/store/` sin modificar los paquetes del sistema operativo base.
3. **Distribución Consistente a la Flota:**
   * Al versionar `flake.lock` en Git, cada equipo que ejecute `git pull && ./switch` obtiene exactamente los mismos binarios verificados criptográficamente, evitando divergencias entre hosts.

---

## 8. Catálogo de Configuraciones Declarativas de Usuario (`raw_configs/` y `modules/shell.nix`)

Home Manager gestiona de forma inmutable las configuraciones del entorno CLI, compositor, escritorio y aplicaciones de usuario. Para el desglose detallado por subsistema, consúltense los documentos dedicados:
* [04.1 Entorno Neovim](../04-desarrollo-shell-y-cli/01-entorno-neovim.md) — Arquitectura de Neovim, `lazy.nvim` y LSP nativo.
* [04.2 Entorno Shell, CLI y DevSecOps](../04-desarrollo-shell-y-cli/02-entorno-shell-cli-y-devsecops.md) — Zsh, Tmux, Git firmado con SSH y toolchain DevSecOps.
* [03.2 Compositor Hyprland y Sesión](../03-escritorio-wayland-y-diseno/02-compositor-hyprland-y-sesion.md) — Hyprland, servicios de sesión, Waybar, Rofi, SwayNC, SwayOSD, Hyprshell y wlogout.
* [01.3 Inventario Completo de Archivos](03-inventario-archivos-repositorio.md) — Inventario completo de archivos del repositorio.

| Componente / Subcarpeta | Origen en el Repositorio | Propósito Técnico |
| :--- | :--- | :--- |
| **Shell, Git y DevSecOps** | [modules/shell.nix](../../modules/shell.nix) | Zsh, `tmux` (prefijo `C-a`, modo `vi`), `zoxide`, `bat`, `direnv` (`nix-direnv`), `gh` (`git_protocol = "ssh"`) y `git` con firma SSH (`gpg.format = "ssh"`), `delta`, `pull.rebase` y `rerere`. |
| **Compositor y Sesión** | [raw_configs/hypr/](../../raw_configs/hypr/), [raw_configs/hyprshell/](../../raw_configs/hyprshell/), [raw_configs/xdg-desktop-portal/](../../raw_configs/xdg-desktop-portal/) | Configuración modular de Hyprland (`hyprland.conf`, `keybindings.conf`, `userprefs.conf`, `windowrules*.conf`, `hypridle.conf`, `hyprlock.conf`, `hyprpaper.conf`), selector `Alt+Tab` (`hyprshell`) y enrutamiento de portales XDG. |
| **Barra, Lanzadores y OSD** | [raw_configs/waybar/](../../raw_configs/waybar/), [raw_configs/rofi/](../../raw_configs/rofi/), [raw_configs/swaync/](../../raw_configs/swaync/), [raw_configs/swayosd/](../../raw_configs/swayosd/), [raw_configs/wlogout/](../../raw_configs/wlogout/) | Plantillas parametrizadas para barra de estado, lanzadores Rofi, centro de notificaciones SwayNC, indicadores OSD y menús de sesión wlogout. |
| **Tematización Qt y Archivos** | [raw_configs/qt5ct/](../../raw_configs/qt5ct/), [raw_configs/qt6ct/](../../raw_configs/qt6ct/), [raw_configs/pcmanfm-qt/](../../raw_configs/pcmanfm-qt/), [raw_configs/rclone/](../../raw_configs/rclone/) | Paridad visual Qt5/Qt6 (`@FONT_SIZE@`), políticas defensivas de PCManFM-Qt y configuración base de Rclone. |
| **Editor de Código** | [raw_configs/nvim/](../../raw_configs/nvim/) | Neovim con `lazy.nvim` (`lockfile` redirigido a `stdpath("data")` por compatibilidad con `/nix/store/` de solo lectura) y API LSP nativa (`vim.lsp.config` / `vim.lsp.enable`). |
| **Explorador CLI y Prompt** | [raw_configs/yazi/](../../raw_configs/yazi/), [raw_configs/starship/](../../raw_configs/starship/) | Gestor de archivos en terminal Yazi (`yazi.toml`, `theme.toml`, invocado con `Super + E`) y prompt Starship (`starship.toml`). |
| **Utilidades y Visor PDF** | [raw_configs/sioyek/](../../raw_configs/sioyek/), [raw_configs/lsd/](../../raw_configs/lsd/), [raw_configs/fastfetch/](../../raw_configs/fastfetch/) | Preferencias y atajos de Sioyek (`prefs_user.config`, `keys_user.config`), listado coloreado (`lsd`) y resumen de hardware (`fastfetch`). |
| **Scripts de Usuario** | [raw_configs/scripts/](../../raw_configs/scripts/) | Scripts operativos enlazados en `~/.local/bin/` mediante [modules/scripts.nix](../../modules/scripts.nix). |
| **Flags Wayland y MIME** | [raw_configs/brave-flags.conf](../../raw_configs/brave-flags.conf), [raw_configs/electron-flags.conf](../../raw_configs/electron-flags.conf), [raw_configs/mimeapps.list](../../raw_configs/mimeapps.list) | Banderas Ozone/Wayland para Brave y aplicaciones Electron, y asociaciones XDG MIME por defecto. |
