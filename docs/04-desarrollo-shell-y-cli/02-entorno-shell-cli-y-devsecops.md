# 04.2 — Entorno Shell, CLI, Productividad y Toolchain DevSecOps

Este documento detalla la configuración declarativa de la capa de usuario orientada a terminal, control de versiones, utilidades CLI/GUI de productividad, asociaciones de escritorio XDG y herramientas de desarrollo y seguridad (DevSecOps). Toda la configuración se aplica a través de Home Manager (`../home.nix`, `../modules/shell.nix`, `../modules/apps.nix`, `../modules/desktop.nix`, `../modules/scripts.nix`) y módulos opcionales de aprovisionamiento de Nivel 1 (`../setup/modules/`).

---

## 1. Identidad de Usuario y Variables de Sesión

La identidad del operador y las preferencias portables se centralizan en un único punto de entrada ([user.nix](../../user.nix)), inyectado como `userConfig` hacia Home Manager ([home.nix](../../home.nix)) y los módulos dependientes.

### 1.1 Parámetros de Identidad (`../user.nix`)

| Campo | Valor Actual | Uso y Módulo Consumidor |
| :--- | :--- | :--- |
| `username` | `"jorge"` | Define `home.username` en `../home.nix` y propietario de la generación Home Manager. |
| `homeDirectory` | `"/home/jorge"` | Define `home.homeDirectory` en `../home.nix` y rutas base de wrappers `.desktop`. |
| `defaultHost` | `"jorge-terciaria"` | Perfil de host por defecto en el flake cuando no se especifica otro objetivo. |
| `gitName` | `"JorgeDoicela"` | Valor de `user.name` en `programs.git.settings` (`../modules/shell.nix`). |
| `gitEmail` | `"ismael02doicela@gmail.com"` | Valor de `user.email` en `programs.git.settings` (`../modules/shell.nix`). |
| `gitSigningKey` | `"~/.ssh/id_ed25519_github.pub"` | Clave pública SSH empleada en `user.signingkey` para firma nativa de commits y tags. |
| `gitSignCommits` | `true` | Habilita `commit.gpgsign` y `tag.gpgsign` en `../modules/shell.nix`. |
| `kbLayout` | `"latam"` | Distribución de teclado inyectada en `hypr/userprefs.conf` (`../modules/desktop.nix`). |
| `kbOptions` | `"ctrl:swap_rwin_rctl"` | Opciones XKB de teclado inyectadas en `hypr/userprefs.conf`. |

### 1.2 Rutas de Ejecutables (`home.sessionPath`)

En `../home.nix` (`home.stateVersion = "24.05"`), el orden de precedencia del `PATH` de sesión agrega tres directorios de usuario:

1. `$HOME/.local/bin`: scripts declarativos y wrappers de aplicaciones (`brave-browser`, `zoom`, `zapzap`, `sioyek`, `esword`, `syncro`, `ssh-ctl`, `vpn-ctl`, entre otros) gestionados por `../modules/scripts.nix`. Al figurar primero, los wrappers interceptan de forma controlada a los binarios del sistema (`/usr/bin/`).
2. `$HOME/.nix-profile/bin`: binarios provistos por Nix y Home Manager en el perfil del usuario.
3. `$HOME/.cargo/bin`: binarios y toolchains compilados o instalados mediante `rustup` y `cargo`.

### 1.3 Variables de Entorno Globales (`home.sessionVariables`)

Declaradas en `../home.nix` para estandarizar el comportamiento de Wayland, GTK, Qt, Electron y locales:

| Variable | Valor | Propósito Técnico |
| :--- | :--- | :--- |
| `XDG_CURRENT_DESKTOP` | `"Hyprland"` | Identifica el escritorio actual para portales XDG y aplicaciones cliente. |
| `XDG_SESSION_TYPE` | `"wayland"` | Declara sesión Wayland nativa para toolkits y wrappers. |
| `XDG_SESSION_DESKTOP` | `"Hyprland"` | Identificador de sesión para servicios de usuario y portales. |
| `GTK_THEME` | `"WhiteSur-Dark"` | Fuerza el tema oscuro en aplicaciones GTK sin depender de configuración manual. |
| `QT_QPA_PLATFORM` | `"wayland;xcb"` | Prioriza backend Wayland nativo en Qt con fallback automático a XWayland (`xcb`). |
| `QT_AUTO_SCREEN_SCALE_FACTOR` | `"1"` | Habilita la lectura de factor de escala de pantalla sin forzar escalado fraccional. |
| `QT_WAYLAND_DISABLE_WINDOWDECORATION` | `"1"` | Elimina decoraciones cliente (CSD) redundantes en aplicaciones Qt bajo Hyprland. |
| `MOZ_ENABLE_WAYLAND` | `"1"` | Fuerza backend Wayland nativo en aplicaciones basadas en Gecko/Mozilla. |
| `ELECTRON_OZONE_PLATFORM_HINT` | `"auto"` | Indica a aplicaciones Electron seleccionar Ozone Wayland cuando la sesión es Wayland. |
| `LOCALE_ARCHIVE` | `"${pkgs.glibcLocalesUtf8}/lib/locale/locale-archive"` | Garantiza tablas de locale UTF-8 consistentes para binarios enlazados contra `glibc` de Nix. |

Adicionalmente, `../modules/style.nix` exporta `XCURSOR_SIZE` y `HYPRCURSOR_SIZE` parametrizados desde `config.mySystem.cursorSize`, y hosts específicos (como `../hosts/jorge-terciaria/default.nix`) añaden variables de aislamiento de GPU (`LIBVA_DRIVER_NAME`, `DRI_PRIME`, `VK_DRIVER_FILES`, `MESA_VK_DEVICE_SELECT`).

---

## 2. Shell Zsh, Prompt Starship y Multiplexor Tmux

La configuración interactiva de terminal se declara en `../modules/shell.nix` y se complementa con `../raw_configs/starship/starship.toml`.

```mermaid
flowchart LR
    A["Alacritty (Debian nativo / Mesa EGL)"] --> B["Zsh (autosuggestion + syntaxHighlighting)"]
    B --> C["Starship Prompt (starship.toml)"]
    B --> D["Tmux (prefijo C-a / vi / RGB)"]
    B --> E["Navegación y Búsqueda (FZF / Zoxide / Yazi / Bat)"]
    B --> F["Entornos por Directorio (direnv + nix-direnv)"]
```

### 2.1 Shell Zsh (`programs.zsh`)

* **Funcionalidades interactivas habilitadas:**
  * `autosuggestion.enable = true`: sugerencias en línea basadas en historial.
  * `syntaxHighlighting.enable = true`: validación y resaltado sintáctico en tiempo real.
* **Alias declarativos (`shellAliases`, 12 entradas):**

| Alias | Comando Expandido | Función |
| :--- | :--- | :--- |
| `drive` | `cd ~/Drive` | Acceso rápido al punto de montaje FUSE de Google Drive. |
| `gdrive` | `cd ~/Drive` | Alias equivalente a `drive`. |
| `ls` | `lsd` | Reemplaza `ls` por `lsd` con iconos y colores configurados. |
| `ll` | `lsd -l` | Listado en formato largo. |
| `la` | `lsd -a` | Listado incluyendo archivos ocultos. |
| `lla` | `lsd -la` | Listado en formato largo incluyendo archivos ocultos. |
| `lt` | `lsd --tree` | Vista en árbol de directorios. |
| `cat` | `bat` | Reemplaza `cat` por `bat` con resaltado de sintaxis. |
| `lg` | `lazygit` | Lanza la interfaz TUI para Git. |
| `ld` | `lazydocker` | Lanza la interfaz TUI para Docker. |
| `Hyprland` | `start-hyprland` | Redirige el inicio manual al lanzador estándar de sesión. |
| `hyprland` | `start-hyprland` | Variante en minúsculas de `Hyprland`. |

* **Función wrapper `y()` (`initContent`):**
  Envuelve `yazi` creando un archivo temporal mediante `mktemp -t "yazi-cwd.XXXXXX"` y pasando `--cwd-file="$tmp"`. Al cerrar `yazi`, lee la ruta escrita en `$tmp`; si no está vacía y difiere de `$PWD`, ejecuta `builtin cd -- "$cwd"` y elimina el archivo temporal. Esto permite que la navegación dentro de Yazi persista en el directorio actual del shell padre.
* **Función wrapper `ssh()` (`initContent`):**
  Evalúa `${TERM:-}` al invocar `ssh` y, si corresponde a un terminal moderno ausente en `ncurses-base` de servidores mínimos (`alacritty*`, `xterm-kitty`, `xterm-ghostty`, `foot*`, `wezterm`, `rio`), delega a `TERM=xterm-256color command ssh "$@"`. Conserva el terminfo nativo en sesiones locales sin modificar `~/.ssh/config`.

### 2.2 Prompt Starship (`programs.starship` y `../raw_configs/starship/starship.toml`)

Habilitado con integración para Zsh (`enableZshIntegration = true`) y Bash (`enableBashIntegration = true`), con configuración enlazada en `~/.config/starship.toml`.

* **Parámetros globales:** `add_newline = false`, `scan_timeout = 1000` ms, `command_timeout = 1000` ms.
* **Estructura visual:** Píldora inicial compuesta por `[os]` sobre fondo `#2c2c2e` y `[directory]` sobre fondo `#1c1c1e` unidos mediante glifos Powerline (`\ue0b6`, `\ue0b4`), seguida de módulos contextuales en línea y salto de línea antes de `$character`.
* **Paleta monocromática:**
  * Superficie primaria de píldora OS: `#2c2c2e` (texto `#ffffff` en negrita).
  * Superficie de directorio: `#1c1c1e` (texto `#ffffff` en negrita).
  * Metadatos de rama, Kubernetes y runtimes: `#e5e5ea` en negrita.
  * Duración de comandos: `#8e8e93` en negrita.
  * Estado de error y cambios Git pendientes: `#ff453a` en negrita.
* **Módulos activos:**

| Módulo | Configuración Principal |
| :--- | :--- |
| `os` | `disabled = false`; símbolo específico `Debian = "\uf306"`. |
| `directory` | `truncation_length = 3`, `truncate_to_repo = true`, `truncation_symbol = "…/"`, indicador de solo lectura `read_only = " \U000f033e"`. |
| `git_branch` | Símbolo `\uf126 `, formato `on [$symbol$branch](bold #e5e5ea) `. |
| `git_status` | Muestra `$all_status$ahead_behind` en `bold #ff453a`. |
| `kubernetes` | `disabled = false`, símbolo `\u2638 `, formato `at [$symbol$context(\($namespace\))]`. Se activa al detectar archivos `*.yaml`, `Dockerfile`, `docker-compose.yml`, `helmfile.yaml` o carpetas `k8s`, `helm`, `kubernetes`, `manifests`, `charts`. |
| `nodejs` | Símbolo `\ued13 `, formato `via [$symbol($version)]`. |
| `rust` | Símbolo `\ue7a8 `, formato `via [$symbol($version)]`. |
| `python` | Símbolo `\uf81f `, formato `via [$symbol($version)]`. |
| `cmd_duration` | `min_time = 500` ms, formato `took [$duration](bold #8e8e93) `. |
| `character` | Glifo `\U000f0627` en `bold white` (éxito) o `bold #ff453a` (código de salida distinto de cero). |

### 2.3 Multiplexor Tmux (`programs.tmux`)

Configurado íntegramente en `../modules/shell.nix`:

| Parámetro / Directiva | Valor | Descripción |
| :--- | :--- | :--- |
| `prefix` | `C-a` | Reemplaza el prefijo estándar `C-b` por ergonomía. |
| `keyMode` | `"vi"` | Navegación y modo copia con atajos estilo Vim. |
| `mouse` | `true` | Selección, redimensionado de paneles y scroll con ratón. |
| `baseIndex` | `1` | Numeración de ventanas iniciando en 1 (alineado con el teclado). |
| `escapeTime` | `0` | Elimina el retardo de la tecla `Esc` (crítico para Neovim). |
| `historyLimit` | `10000` | Límite de líneas en el buffer de desplazamiento por panel. |
| `terminal` | `"tmux-256color"` | Declaración de capacidades de terminal dentro de Tmux. |
| `terminal-overrides` | `",alacritty:RGB"` | Habilita soporte TrueColor (24-bit RGB) en Alacritty. |
| `renumber-windows` | `on` | Renumera automáticamente las ventanas al cerrar una intermedia. |
| `status-position` | `top` | Ubica la barra de estado en el borde superior. |

* **Atajos personalizados (`extraConfig`):**
  * `Prefix + |`: división horizontal (`split-window -h`) preservando `#{pane_current_path}`.
  * `Prefix + -`: división vertical (`split-window -v`) preservando `#{pane_current_path}`.
  * `Prefix + c`: nueva ventana preservando `#{pane_current_path}`.
  * `Prefix + h / j / k / l`: navegación entre paneles (izquierda, abajo, arriba, derecha).
* **Estética de barra y bordes:** Fondo `#1c1c1e`, texto `#f5f5f7`, indicador de sesión izquierda en `#ffffff` con texto `#000000` negrita, reloj derecho en `#8e8e93`, ventana activa en `#2c2c2e` con texto `#ffffff`, bordes inactivos `#2c2c2e` y borde activo `#ffffff`.

### 2.4 FZF, Zoxide, Bat, Direnv y Xresources

* **FZF (`programs.fzf`):** Integrado en Zsh y Bash. Opciones declaradas en `defaultOptions`:
  * Disposición: `--height 45%`, `--layout=reverse`, `--border`.
  * Paleta monocromática: `fg:#f5f5f7`, `bg:#0d0d0f`, `hl:#ffffff`, `fg+:#ffffff`, `bg+:#2c2c2e`, `hl+:#ffffff`, `info:#8e8e93`, `prompt:#ffffff`, `pointer:#ffffff`, `marker:#ffffff`, `spinner:#ffffff`, `header:#8e8e93`.
* **Zoxide (`programs.zoxide`):** Habilitado con `enableZshIntegration = true` y `enableBashIntegration = true` para navegación frecuencial de directorios.
* **Bat (`programs.bat`):** Configurado con `theme = "TwoDark"` y `style = "numbers,changes,header"`.
* **Direnv (`programs.direnv`):** Habilitado para Zsh y Bash con `nix-direnv.enable = true` para caché persistente de entornos `devShell` de Nix Flakes por directorio.
* **Xresources (`xresources.properties`):** Fija `Xcursor.theme = config.mySystem.cursorTheme` (`"macOS"` por defecto) y `Xcursor.size = config.mySystem.cursorSize` para clientes X11/XWayland.

---

## 3. Control de Versiones y Seguridad Git

Definido en `../modules/shell.nix` bajo `programs.git`, `programs.delta` y `programs.gh`.

### 3.1 Configuración Endurecida de Git (`programs.git`)

| Clave Git | Valor | Propósito |
| :--- | :--- | :--- |
| `user.name` | `userConfig.gitName` (`JorgeDoicela`) | Identidad de autoría de commits. |
| `user.email` | `userConfig.gitEmail` (`ismael02doicela@gmail.com`) | Correo electrónico de autoría. |
| `user.signingkey` | `userConfig.gitSigningKey` (`~/.ssh/id_ed25519_github.pub`) | Clave pública SSH usada para firma criptográfica. |
| `gpg.format` | `"ssh"` | Utiliza el formato nativo de firma SSH de Git sin dependencia de GnuPG. |
| `commit.gpgsign` | `userConfig.gitSignCommits` (`true`) | Firma obligatoria de todos los commits. |
| `tag.gpgsign` | `userConfig.gitSignCommits` (`true`) | Firma obligatoria de todas las etiquetas anotadas. |
| `init.defaultBranch` | `"main"` | Rama inicial estándar para repositorios nuevos. |
| `pull.rebase` | `true` | Mantiene historial lineal al integrar cambios remotos. |
| `fetch.prune` | `true` | Depura referencias remotas eliminadas en cada `fetch`. |
| `rerere.enabled` | `true` | Registra resoluciones de conflictos para reutilizarlas automáticamente. |
| `diff.algorithm` | `"histogram"` | Algoritmo de diferencias más legible frente a bloques movidos o refactorizados. |
| `core.autocrlf` | `"input"` | Normaliza saltos de línea a `LF` al confirmar sin alterar archivos al hacer checkout. |

### 3.2 Pager Delta y GitHub CLI

* **Delta (`programs.delta`):** Habilitado con `enableGitIntegration = true` y opciones `navigate = true`, `dark = true`, `line-numbers = true` y `side-by-side = false`.
* **GitHub CLI (`programs.gh`):** Habilitado con `settings.git_protocol = "ssh"`, asegurando que clonaciones y remotos utilicen autenticación SSH en coherencia con la clave de firma.

---

## 4. Terminal Alacritty y Aplicaciones de Productividad CLI/GUI

Configurado principalmente en `../modules/apps.nix`, `../modules/desktop.nix`, `../modules/scripts.nix` y los archivos estáticos en `../raw_configs/`.

### 4.1 Terminal Alacritty (`programs.alacritty`)

* **Estrategia de binario (`package = null`):** Home Manager genera únicamente el archivo de configuración declarativo, delegando la ejecución al binario nativo de Debian (`/usr/bin/alacritty`). Esto garantiza compatibilidad directa con la ABI de Mesa/EGL y controladores DRM/AMDGPU/Intel del sistema operativo en Wayland.
* **Comportamiento general y ventana:**
  * `general.live_config_reload = true`.
  * `scrolling`: `history = 10000`, `multiplier = 3`.
  * `window.dynamic_title = true`.
  * `window.padding`: adaptativo según densidad tipográfica del host (`x = 10, y = 10` cuando `config.mySystem.fontSize < 10`, como en `jorge-secundaria` con `9pt`; `x = 14, y = 14` en hosts de `10pt` o superior, como `jorge-terciaria` con `11pt`).
  * `window.opacity` y `window.blur`: controlados por `config.mySystem.performanceProfile`. En perfil `"low"` se fija `opacity = 1.0` y `blur = false` (modo sólido sin composición alpha); en perfiles `"balanced"` y `"full"` se aplica `opacity = 0.82` y `blur = true`.
* **Tipografía y cursor:**
  * Familia: `JetBrainsMono Nerd Font Mono` (`Regular`, `Bold`, `Italic`), tamaño `config.mySystem.fontSize`.
  * Cursor: `style = { shape = "Beam"; blinking = "On"; }`, `vi_mode_style = { shape = "Block"; }`.
* **Paleta de colores (macOS Oscuro):**

| Grupo | Clave | Valor Hexadecimal |
| :--- | :--- | :--- |
| `primary` | `background` / `foreground` | `#1c1c1e` / `#f5f5f7` |
| `selection` | `background` / `foreground` | `#0a84ff` / `#ffffff` |
| `cursor` | `cursor` / `text` | `#0a84ff` / `#ffffff` |
| `normal` | `black`, `red`, `green`, `yellow` | `#2c2c2e`, `#ff453a`, `#30d158`, `#ff9f0a` |
| `normal` | `blue`, `magenta`, `cyan`, `white` | `#0a84ff`, `#bf5af2`, `#64d2ff`, `#e5e5ea` |
| `bright` | `black`, `red`, `green`, `yellow` | `#3a3a3c`, `#ff6961`, `#32d74b`, `#ffd60a` |
| `bright` | `blue`, `magenta`, `cyan`, `white` | `#409cff`, `#da8fff`, `#70d7ff`, `#ffffff` |

### 4.2 LSD, Fastfetch y Yazi

* **LSD (`../raw_configs/lsd/`):**
  * `config.yaml`: desactiva modo clásico (`classic: false`), muestra bloques `permission`, `user`, `group`, `size`, `date`, `name` con cabecera (`header: true`), `layout: grid`, agrupación de directorios primero (`dir-grouping: first`), orden por nombre ascendente, formato de fecha `'+%A, %d %B %Y, %R'`, `permission: rwx`, iconos `theme: fancy` (`when: auto`), `symlink-arrow: ⇒`, `dereference: false` y `hyperlink: never`.
  * `colors.yaml`: esquema `custom` de 256 colores (usuario `230`, grupo `187`, permisos `dark_yellow`/`dark_blue`/`dark_green`/`5`/`245`, fechas `40`/`42`/`36`, tamaños `245`/`229`/`216`/`172`, `tree-edge: 245`).
  * `icons.yaml`: asignaciones específicas por nombre (`.trash`, `.cargo`, `.emacs.d`, `a.out`), extensión (`go`, `hs`, `rs`, `lua`, `md`, `pdf`, `png`) y tipo de archivo (`dir`, `file`, `pipe`, `socket`, `executable`, `symlink-dir`, `symlink-file`, `device-char`, `device-block`, `special`).
* **Fastfetch (`../raw_configs/fastfetch/config.jsonc`):**
  * Utiliza el logo ASCII de `Debian` y separador `" : "`.
  * Estructura la salida en dos bloques delimitados por marcos Unicode:
    * Bloque superior: salida dinámica de `hyprctl splash` (fallback `Bienvenido`), `chassis`, `os`, `kernel`, `packages`, `display` (`{1}x{2} @ {3}Hz [{7}]`), `terminal` y `wm`.
    * Bloque inferior: `title`, `cpu` (`{1} @ {7}`), `gpu` (modelo), `gpu` (driver), `memory`, `disk` sobre `/` mostrando edad del SO (`{days} days`), `uptime` y muestra de colores con símbolo `circle`.
* **Yazi (`../raw_configs/yazi/`):**
  * `yazi.toml`: proporción de paneles `ratio = [1, 3, 4]` (priorizando vista previa de código), `show_hidden = true`, `show_symlink = true`, ordenación por fecha de modificación descendente (`sort_by = "mtime"`, `sort_reverse = true`), `scrolloff = 5`, `mouse_events = ["click", "scroll"]`. El opener `edit` invoca `nvim "$@"` en modo bloqueante. La vista previa limita imágenes a `600x900` usando el filtro ligero `image_filter = "triangle"`.
  * `theme.toml`: separadores redondeados en barra de estado (``, ``) y reglas cromáticas por tipo (`text/*` en `#0a84ff`, `application/json` en `#ffd60a`, `*.sh` en `#30d158`).

### 4.3 Sioyek (`../raw_configs/sioyek/`)

Visor PDF orientado a lectura técnica y estudio, ejecutado además a través del wrapper `~/.local/bin/sioyek` (`../modules/scripts.nix`) para prevenir corrupción de caché ante PDFs modificados.

* **Paleta Space Gray (`prefs_user.config`, valores RGB normalizados `0.00` a `1.00`):**
  * `custom_background_color`: `0.11 0.11 0.12`
  * `custom_text_color`: `0.96 0.96 0.97`
  * `page_separator_color`: `0.11 0.11 0.12`
  * `search_highlight_color`: `1.00 0.62 0.04`
  * `status_bar_color`: `0.11 0.11 0.12`
  * `status_bar_text_color`: `0.96 0.96 0.97`
* **Atajos personalizados sin teclas de función `F1`-`F12` (`keys_user.config`):**

| Atajo | Comando Sioyek | Acción |
| :--- | :--- | :--- |
| `d` | `toggle_custom_color` | Alterna la paleta Space Gray oscura personalizada. |
| `<space>` | `screen_down` | Avanza un salto de pantalla. |
| `<S-<space>>` | `screen_up` | Retrocede un salto de pantalla. |
| `<backspace>` | `screen_up` | Retrocede un salto de pantalla (alternativo). |
| `<A-Enter>` | `toggle_fullscreen;toggle_statusbar` | Alterna pantalla completa y visibilidad de barra de estado. |
| `<A-f>` | `toggle_fullscreen;toggle_statusbar` | Alternativa a `Alt + Enter` para modo lectura inmersivo. |
| `w` | `fit_to_page_width_smart` | Ajuste inteligente al ancho de página. |
| `<A-h>` | `toggle_highlight` | Alterna resaltado de enlaces en el documento. |
| `<A-d>` | `toggle_dark_mode` | Alterna inversión de modo oscuro nativo. |
| `<A-p>` | `toggle_presentation_mode` | Alterna modo presentación. |
| `<A-m>` | `toggle_mouse_drag_mode` | Alterna arrastre de documento con ratón. |
| `<A-v>` | `toggle_visual_scroll` | Alterna desplazamiento visual. |
| `<A-c>` | `toggle_window_configuration` | Abre/cierra configuración de ventana auxiliar (portales). |
| `<A-s>` | `toggle_synctex` | Alterna integración SyncTeX para documentos LaTeX. |

### 4.4 PCManFM-Qt (`../raw_configs/pcmanfm-qt/settings.conf`)

Desplegado por `../modules/desktop.nix` en `~/.config/pcmanfm-qt/default/settings.conf` con `force = true`:

* **Integración de herramientas (`[System]`):** `FallbackIconThemeName=Tela-circle-dark`, `Archiver=lxqt-archiver`, `Terminal=alacritty`, `SIUnit=false`.
* **Miniaturas restringidas a disco local (`[Thumbnail]`):** `ShowThumbnails=true`, `ThumbnailLocalFilesOnly=true`, `MaxThumbnailFileSize=2048` KB y `MaxExternalThumbnailFileSize=-1`. Esta restricción evita descargas masivas o bloqueos de E/S sobre montajes remotos como Google Drive (`~/Drive`).
* **Panel lateral depurado (`[Places]`):** Habilita `PlacesHome`, `PlacesTrash`, `PlacesComputer`, `PlacesDevices` y `PlacesBookmarks`; desactiva `PlacesNetwork=false`, `PlacesDesktop=false`, `PlacesApplications=false` y `PlacesRoot=false` para eliminar sondeos de red y ruido visual.
* **Comportamiento y volúmenes (`[Behavior]`, `[FolderView]`, `[Volume]`, `[Window]`):** `ShowHidden=true`, `UseTrash=true`, `ConfirmDelete=true`, `SortFolderFirst=true`, `ShowMenuBar=false`, `PathBarButtons=true`, `MountOnStartup=false`, `MountRemovable=true`, `AutoRun=false` y `CloseOnUnmount=true`.

### 4.5 Flags de Navegadores, Electron y Asociaciones XDG

* **Flags base de Chromium/Brave (`../raw_configs/brave-flags.conf`):**
  * `--ozone-platform-hint=auto` y `--ozone-platform=wayland`.
  * `--enable-gpu-rasterization`, `--enable-zero-copy`, `--ignore-gpu-blocklist`.
  * `--enable-features=WaylandWindowDecorations,VaapiVideoDecodeLinuxGL,VaapiVideoDecodeLinuxZeroCopyGL,AcceleratedVideoDecodeLinuxGL,AcceleratedVideoDecodeLinuxZeroCopyGL`.
* **Parametrización por host en `../modules/apps.nix`:**
  El contenido base se compone dinámicamente añadiendo:
  1. `--force-device-scale-factor=${config.mySystem.browserScale}` si `browserScale != "1"` (ej. `0.8` en `jorge-secundaria` para pantalla 768p).
  2. Cada elemento de `config.mySystem.extraBrowserFlags` en líneas separadas (ej. `--render-node-override=/dev/dri/by-path/pci-0000:00:02.0-render` en `jorge-terciaria` para fijar la iGPU Intel).
  El resultado idéntico se escribe en `brave-flags.conf`, `brave-browser-flags.conf` y `chromium-flags.conf`. Adicionalmente, el wrapper `~/.local/bin/brave-browser` (`../modules/scripts.nix`) parsea `~/.config/brave-flags.conf` y delega en `/usr/bin/brave-browser-stable`.
* **Flags de Electron (`../raw_configs/electron-flags.conf`):**
  Define `--ozone-platform-hint=auto` y `--ozone-platform=wayland`.
* **Asociaciones MIME (`../raw_configs/mimeapps.list`, `force = true`):**

| Tipo MIME / Esquema | Aplicación por Defecto (`[Default Applications]`) | Asociaciones Adicionales (`[Added Associations]`) |
| :--- | :--- | :--- |
| `inode/directory` | `pcmanfm-qt.desktop` | - |
| `text/html`, `http`, `https`, `about`, `unknown`, `mailto` | `brave-browser.desktop` | - |
| `application/pdf` | `sioyek.desktop` | `brave-browser.desktop`, `onlyoffice-desktopeditors.desktop` |
| `text/markdown` | - | `nvim.desktop` |
| `zoommtg`, `zoomus`, `tel`, `callto`, `zoomphonecall`, `zoomphonesms`, `zoomcontactcentercall`, `application/x-zoom` | `Zoom.desktop` | `Zoom.desktop` |
| `x-scheme-handler/whatsapp` | `com.rtosta.zapzap.desktop` | `com.rtosta.zapzap.desktop` |
| `x-scheme-handler/antigravity` | `antigravity-app.desktop` | `antigravity-app.desktop` |

### 4.6 Gestión Declarativa de Entradas `.desktop`

Para mantener el lanzador Rofi libre de duplicados, utilidades CLI o configuradores de sistema, `../modules/apps.nix` genera archivos de anulación en `~/.local/share/applications/` con `NoDisplay=true`.

* **27 entradas ocultas declarativamente (`hiddenEntries`):**
  * **Grupo `hiddenOfficeEntries` (16 entradas):** `base`, `calc`, `draw`, `impress`, `math`, `startcenter`, `writer`, `xsltfilter`, `libreoffice-base`, `libreoffice-calc`, `libreoffice-draw`, `libreoffice-impress`, `libreoffice-math`, `libreoffice-startcenter`, `libreoffice-writer`, `libreoffice-xsltfilter`.
  * **Grupo `hiddenSystemEntries` (11 entradas):** `winetricks`, `rofi`, `rofi-theme-selector`, `pcmanfm-qt-desktop-pref`, `qt5ct`, `qt6ct`, `nwg-look`, `org.freedesktop.IBus.Setup`, `nvim`, `btop`, `yazi`.

* **Overrides y lanzadores personalizados:**

| Archivo `.desktop` | Origen Nix | Ejecutable Invocado | Propósito Técnico |
| :--- | :--- | :--- | :--- |
| `Zoom.desktop` | `../modules/apps.nix` | `~/.local/bin/zoom %U` | Aplica patrón Raise-or-Launch en Hyprland y purga `QT_STYLE_OVERRIDE`, `QT_QPA_PLATFORMTHEME` y `QT_PLUGIN_PATH` para evitar pantalla negra en el Qt 6 empaquetado de Zoom. |
| `com.rtosta.zapzap.desktop` | `../modules/apps.nix` | `~/.local/bin/zapzap %u` | Sanitiza argumentos `%u` vacíos, aplica Raise-or-Launch y despacha de forma unívoca al Flatpak `com.rtosta.zapzap` evitando instancias duplicadas. |
| `esword.desktop` | `../modules/scripts.nix` | `~/.local/bin/esword` | Lanza e-Sword en el prefix Wine aislado `~/.wine-esword` (`WINEARCH=win32`) purgando `DISPLAY` para forzar `winewayland.drv` y evitar congelamientos en XWayland. |

---

## 5. Toolchain de Desarrollo y DevSecOps

La capa de ingeniería combina paquetes declarativos sin demonios residentes (Nivel 2, `../modules/apps.nix` y `../home.nix`) con módulos opcionales de Nivel 1 instalados vía APT en `../setup/modules/` cuando requieren repositorios del proveedor o capacidades privilegiadas del sistema (como `setuid` en `dumpcap` para captura de paquetes).

| Categoría | Paquete / Herramienta | Capa y Origen | Rol y Notas Técnicas |
| :--- | :--- | :--- | :--- |
| JavaScript / TypeScript | `nodejs_22`, `pnpm` | Nivel 2 (`../modules/apps.nix`) | Runtime Node.js Active LTS fijado a versión 22 y gestor de paquetes `pnpm`. |
| Python | `uv`, `ruff` | Nivel 2 (`../modules/apps.nix`) | Gestión determinista de entornos/paquetes Python (`uv`) y linter/formatter de alto rendimiento (`ruff`). |
| Rust | `rustup` | Nivel 2 (`../modules/apps.nix`) | Gestor de toolchains (`rustc`, `cargo`, `clippy`, `rustfmt`, `rust-analyzer`) con binarios expuestos vía `$HOME/.cargo/bin` en `../home.nix`. |
| .NET | `dotnet-sdk-10.0` | Nivel 1 (`../setup/modules/dotnet.sh`) | SDK oficial provisto desde el repositorio APT de Microsoft (`microsoft-prod.list` + `microsoft-prod.gpg`). |
| Neovim, Parsers y Linters | `neovim`, `tree-sitter`, `ripgrep`, `fd`, `stylua`, `shfmt`, `shellcheck` | Nivel 2 (`../modules/apps.nix`) | Editor base (configurado en `../raw_configs/nvim`), compilación de gramáticas Tree-sitter, búsqueda rápida y análisis estático para Lua y Shell. |
| Documentos y Maquetación | `libreoffice`, `typst` | Nivel 2 (`../modules/apps.nix`) | Suite ofimática (con accesos secundarios ocultos en Rofi) y sistema moderno de composición tipográfica técnica (`typst`). |
| Git y Contenedores (TUI) | `lazygit`, `lazydocker` | Nivel 2 (`../modules/apps.nix`) | Interfaces de terminal bajo demanda accesibles vía alias `lg` y `ld`. |
| Seguridad y Secretos | `gitleaks`, `trivy`, `age`, `sops` | Nivel 2 (`../modules/apps.nix`) | Detección de secretos en repositorios (`gitleaks`), escaneo de vulnerabilidades en imágenes/dependencias (`trivy`) y cifrado declarativo de secretos (`age`, `sops`). |
| Análisis de Red y Móvil | `wireshark`, `tshark`, `adb` | Nivel 1 (`../setup/modules/netsec.sh`) | Módulo opcional APT; configura `wireshark-common/install-setuid = true` y agrega al usuario al grupo `wireshark` para captura sin `root`. |
| Cliente VPN WireGuard | `wireguard-tools`, `openresolv`, `vpn-ctl` | Nivel 1 (`../setup/modules/vpn.sh`) + Nivel 2 (`../modules/scripts.nix`) | Módulo opcional APT con arranque manual; `vpn-ctl` gestiona el túnel `wg0`, importa perfiles `0600` y alimenta Waybar (`custom/vpn`). |
| Utilidades Base CLI | `rclone`, `jq`, `socat`, `nixfmt`, `tree`, `which`, `btop` | Nivel 2 (`../modules/apps.nix`, `../home.nix`) | Sincronización/FUSE en la nube, procesamiento JSON en wrappers Hyprland, sockets IPC, formateo Nix y monitorización de recursos. |

---

## Navegación

* [Volver al Índice General de Documentación](../00-indice-general.md)
