# 03.2 — Compositor Hyprland y Arquitectura de Sesión Wayland

Este documento especifica la arquitectura de arranque de la sesión gráfica Wayland bajo **Hyprland**, el orden de carga declarativo de archivos de configuración, la parametrización por host inyectada desde [modules/desktop.nix](../../modules/desktop.nix), el sistema de reglas de ventanas y capas, la gestión de inactividad y bloqueo, los portales XDG y las unidades `systemd --user` que sostienen el entorno de escritorio.

---

## 1. Arquitectura de Sesión Wayland y Flujo de Arranque

El inicio de sesión se divide en tres etapas deterministas: el gestor de pantalla del sistema base (**SDDM** en modo Wayland), la evaluación en cascada de [raw_configs/hypr/hyprland.conf](../../raw_configs/hypr/hyprland.conf) y la elevación del grafo de unidades de usuario mediante `hyprland-session.target`.

```mermaid
flowchart TD
    SDDM["SDDM (Wayland Display Manager)"] --> HYPR["Hyprland Compositor"]
    HYPR --> SRC["Carga secuencial via source"]

    subgraph "Cadena de Carga (hyprland.conf)"
        SRC --> S1["1. monitors.conf"]
        S1 --> S2["2. env base + host-env.conf"]
        S2 --> S3["3. windowrules.conf"]
        S3 --> S4["4. windowrules-opacity.conf"]
        S4 --> S5["5. keybindings.conf"]
        S5 --> S6["6. userprefs.conf -> performance.conf"]
    end

    HYPR --> DBUS["dbus-update-activation-environment --systemd"]
    DBUS --> IMP["systemctl --user import-environment"]
    IMP --> TGT["systemctl --user start hyprland-session.target"]

    subgraph "Unidades Systemd de Usuario"
        TGT --> GVFS["gvfs-udisks2-volume-monitor.service"]
        TGT --> GS["graphical-session.target"]
        GS --> SWAYNC["swaync.service"]
        GS --> SWAYOSD["swayosd.service"]
        GS --> WLSUNSET["wlsunset.service"]
        GS --> HYPRSHELL["hyprshell.service"]
        GS --> RCLONE["rclone-gdrive.service"]
        GS --> KBD["kbd-backlight.service (condicional Dell)"]
    end

    subgraph "Procesos Directos (exec-once)"
        HYPR --> POLKIT["hyprpolkitagent (cadena de fallback)"]
        HYPR --> WAYBAR["start_waybar.sh"]
        HYPR --> PAPER["hyprpaper"]
        HYPR --> IDLE["hypridle"]
        HYPR --> CURSOR["hyprctl setcursor $XCURSOR_THEME"]
        S6 --> CLIP["wl-clip-persist + cliphist (text/image)"]
    end
```

### 1.1. Orden Exacto de Carga `source` en `hyprland.conf`

Hyprland evalúa las directivas de arriba hacia abajo; las definiciones posteriores sobrescriben a las anteriores. El orden declarado en [raw_configs/hypr/hyprland.conf](../../raw_configs/hypr/hyprland.conf) responde a una jerarquía de precedencia estricta:

| Orden | Archivo Cargado (`~/.config/hypr/...`) | Origen en el Repositorio / Generación Nix | Responsabilidad y Precedencia |
| :---: | :--- | :--- | :--- |
| **1** | `monitors.conf` | Definido por host en `hosts/<host>/` o fallback `lib.mkDefault` en [modules/desktop.nix](../../modules/desktop.nix) | Declara geometría de pantallas, frecuencias y áreas reservadas antes de inicializar ventanas o capas. |
| **2** | `host-env.conf` | Generado dinámicamente en [modules/desktop.nix](../../modules/desktop.nix) desde `mySystem.hyprHostEnv` | Inyecta variables `env` específicas de hardware tras las variables base de Wayland/Qt/Electron. |
| **3** | `windowrules.conf` | [raw_configs/hypr/windowrules.conf](../../raw_configs/hypr/windowrules.conf) | Reglas funcionales de comportamiento (`idle_inhibit`, `float`, `tile`, `pin`, Wine/e-Sword) y `layerrule`. |
| **4** | `windowrules-opacity.conf` | [raw_configs/hypr/windowrules-opacity.conf](../../raw_configs/hypr/windowrules-opacity.conf) (o stub vacío en perfil `low`) | Reglas de opacidad activa/inactiva por clase de aplicación. |
| **5** | `keybindings.conf` | [raw_configs/hypr/keybindings.conf](../../raw_configs/hypr/keybindings.conf) | Mapa completo de atajos tras definir `$mainMod` y `$scrPath`. |
| **6** | `userprefs.conf` | Plantilla [raw_configs/hypr/userprefs.conf](../../raw_configs/hypr/userprefs.conf) procesada con `builtins.replaceStrings` | Preferencias de entrada, portapapeles, animaciones Bezier y overrides estéticos por host. |
| **6.1** | `./performance.conf` (incluido dentro de `userprefs.conf`) | Generado dinámicamente en [modules/desktop.nix](../../modules/desktop.nix) según `mySystem.performanceProfile` | Sobrescribe `decoration` (`blur`, `shadow`, `opacity`), `animations.enabled` y `col.inactive_border` según el perfil del equipo. |

> [!NOTE]
> Dentro de [raw_configs/hypr/userprefs.conf](../../raw_configs/hypr/userprefs.conf), los bloques finales `general` (`border_size`, `col.active_border`) y `decoration` (`rounding`) se colocan después de `source = ./performance.conf` para garantizar que los parámetros geométricos y de acento de cada host prevalezcan sobre los valores base de `hyprland.conf`.

---

## 2. Configuración Principal y Preferencias Parametrizadas

### 2.1. Núcleo del Compositor (`raw_configs/hypr/hyprland.conf`)

El archivo [raw_configs/hypr/hyprland.conf](../../raw_configs/hypr/hyprland.conf) establece el entorno base de la sesión Wayland y los valores por defecto del compositor antes de aplicar personalizaciones por host.

#### Variables de Entorno (`env`)

| Variable | Valor Declarado | Propósito Técnico |
| :--- | :--- | :--- |
| `XDG_CURRENT_DESKTOP` | `Hyprland` | Identifica el escritorio ante `xdg-desktop-portal` y aplicaciones clientes. |
| `XDG_SESSION_TYPE` | `wayland` | Declara el protocolo gráfico activo. |
| `XDG_SESSION_DESKTOP` | `Hyprland` | Metadato de sesión para `systemd` y `logind`. |
| `PATH` | `$HOME/.nix-profile/bin:/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:$HOME/.local/bin:$PATH` | Prioriza binarios declarativos de Nix y wrappers de `~/.local/bin` antes de `/usr/bin`. |
| `XDG_CONFIG_HOME` / `CACHE` / `DATA` / `STATE` | `$HOME/.config`, `.cache`, `.local/share`, `.local/state` | Normaliza rutas base XDG para todos los procesos hijos. |
| `QT_QPA_PLATFORM` | `wayland;xcb` | Prioriza Wayland nativo en Qt con respaldo automático a XWayland. |
| `QT_AUTO_SCREEN_SCALE_FACTOR` | `1` | Habilita cálculo de densidad en aplicaciones Qt. |
| `QT_WAYLAND_DISABLE_WINDOWDECORATION` | `1` | Elimina barras de título duplicadas del lado cliente (CSD) en ventanas Qt. |
| `QT_QPA_PLATFORMTHEME` | `qt6ct` | Delega paleta, tipografía e iconos Qt al perfil gestionado por `qt6ct`. |
| `MOZ_ENABLE_WAYLAND` | `1` | Fuerza backend Wayland nativo en navegadores Gecko/Mozilla. |
| `ELECTRON_OZONE_PLATFORM_HINT` | `auto` | Selecciona backend Ozone Wayland automáticamente en aplicaciones Electron. |

#### Secciones Base de Comportamiento y Estética

* **`general`**: `gaps_in = 2`, `gaps_out = 4`, `border_size = 1`, `col.active_border = rgba(ffffffff)`, `col.inactive_border = rgba(1c1c1eff)`, `layout = dwindle`, `resize_on_border = true`.
* **`decoration`**: `rounding = 14`, `active_opacity = 1.0`, `inactive_opacity = 0.95`, `fullscreen_opacity = 1.0`; subbloque `shadow` (`enabled = true`, `range = 30`, `render_power = 4`, `color = rgba(00000055)`); subbloque `blur` (`enabled = true`, `size = 10`, `passes = 3`, `new_optimizations = true`, `ignore_opacity = true`, `xray = false`). Estos valores actúan como base y son ajustados por `performance.conf` y `userprefs.conf`.
* **`dwindle` y `master`**: `dwindle.preserve_split = true` mantiene la orientación de división al mover ventanas; `master.new_status = master` prepara el layout alternativo.
* **`misc`**: `disable_hyprland_logo = true`, `disable_splash_rendering = true`, `force_default_wallpaper = 0`, `vrr = 0`.
* **`xwayland`**: `force_zero_scaling = true` desactiva el reescalado fraccional borroso en clientes X11/XWayland, coherente con la política de escala fija `1.0` en monitores.
* **Variables globales**: `$mainMod = SUPER` y `$scrPath = ~/.config/hypr/scripts`.
* **Desenfoque de capas (`blurls`)**: aplicado explícitamente a `waybar`, `rofi`, `swaync-control-center` y `swaync-notification-window`.

#### Procesos de Inicio (`exec-once`)

1. **Propagación de entorno y arranque de sesión systemd**:
   * `dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP`
   * `systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP`
   * `systemctl --user start hyprland-session.target`
2. **Cadena de fallback de autenticación Polkit**:
   Verifica si `hyprpolkitagent` ya está ejecutándose (por ejemplo, vía unidad systemd) antes de recorrer una cadena ordenada de agentes disponibles en Debian:
   ```text
   pgrep -x hyprpolkitagent >/dev/null || hyprpolkitagent || /usr/lib/mate-polkit/polkit-mate-authentication-agent-1 || /usr/lib/polkit-kde-authentication-agent-1 || /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 || lxsession &
   ```
3. **Componentes gráficos residentes**:
   * `bash ~/.config/hypr/start_waybar.sh &`: exporta `LOCALE_ARCHIVE` inyectado desde Nix, termina instancias previas (`waybar` y `.waybar-wrapped`), consulta `hyprctl monitors -j` para leer el campo `transform` del monitor principal y lanza `config_vertical.json` si la rotación es 90°/270° (`transform` igual a `1` o `3`) o `config.json` en orientación horizontal.
   * `hyprpaper &`: demonio de fondos de pantalla.
   * `hypridle &`: demonio de temporizadores de inactividad.
   * `hyprctl setcursor $XCURSOR_THEME $HYPRCURSOR_SIZE`: sincroniza el tema (`macOS` por defecto) y tamaño del cursor por host desde el primer fotograma, leyendo las variables exportadas en `hypr/host-env.conf`.

---

### 2.2. Preferencias Parametrizadas (`raw_configs/hypr/userprefs.conf`)

El módulo [modules/desktop.nix](../../modules/desktop.nix) procesa [raw_configs/hypr/userprefs.conf](../../raw_configs/hypr/userprefs.conf) mediante `builtins.replaceStrings`, inyectando 8 tokens deterministas derivados de la configuración del usuario y del perfil del host (`mySystem` en [modules/style.nix](../../modules/style.nix)):

| Token Nix | Expresión de Origen | Valor por Defecto | Destino en `userprefs.conf` |
| :--- | :--- | :--- | :--- |
| `@KB_LAYOUT@` | `userConfig.kbLayout` | Definido en `user-config.nix` | `input.kb_layout` |
| `@KB_OPTIONS@` | `userConfig.kbOptions` | Definido en `user-config.nix` | `input.kb_options` |
| `@CURSOR_SENSITIVITY@` | `config.mySystem.cursorSensitivity` | `"0.2"` | `input.sensitivity` |
| `@SCROLL_FACTOR@` | `config.mySystem.scrollFactor` | `"0.75"` | `input.scroll_factor` y `input.touchpad.scroll_factor` |
| `@LOCALE_ARCHIVE@` | `"${pkgs.glibcLocalesUtf8}/lib/locale/locale-archive"` | Ruta inmutable en `/nix/store/` | `env = LOCALE_ARCHIVE,...` |
| `@HYPR_BORDER_SIZE@` | `toString config.mySystem.hyprBorderSize` | `1` | `general.border_size` |
| `@HYPR_ACTIVE_BORDER@` | `config.mySystem.hyprActiveBorder` | `"rgba(ffffffff)"` | `general.col.active_border` |
| `@HYPR_ROUNDING@` | `toString config.mySystem.hyprRounding` | `14` | `decoration.rounding` |

Adicionalmente, [raw_configs/hypr/userprefs.conf](../../raw_configs/hypr/userprefs.conf) define:

* **Teclado y touchpad**: `numlock_by_default = true`, `repeat_rate = 45`, `repeat_delay = 250` y `touchpad.natural_scroll = no`.
* **Ajustes misceláneos y entorno**: `misc.disable_watchdog_warning = true`, `env = WLOGOUT_STYLE,1` y extensión de `XDG_DATA_DIRS` para incluir rutas de Nix y Flatpak (`$HOME/.local/share`, `$HOME/.nix-profile/share`, `/usr/local/share`, `/usr/share`, `$HOME/.local/share/flatpak/exports/share`, `/var/lib/flatpak/exports/share`).
* **Daemonización del portapapeles Wayland**:
  * `wl-clip-persist --clipboard regular`: mantiene disponible el contenido del portapapeles tras cerrar la aplicación origen.
  * `wl-paste --type text --watch cliphist -max-items 500 store`: registra historial de texto con límite de 500 entradas.
  * `wl-paste --type image --watch cliphist -max-items 500 store`: registra historial de imágenes con el mismo límite.
* **Regla de ventana `jorge_vlc`**: captura `match:class = ^(vlc)$` en modo flotante centrado con dimensiones proporcionales `(monitor_w*0.55) (monitor_h*0.45)`.
* **Curvas Bezier y animaciones**:
  * Curvas declaradas: `wind` (`0.05, 0.9, 0.1, 1.05`), `winIn` (`0.1, 1.1, 0.1, 1.1`), `winOut` (`0.3, -0.3, 0, 1`) y `liner` (`1, 1, 1, 1`).
  * Animaciones activas: `windows`, `windowsMove` y `workspaces` con `wind` (duración `3`, estilo `slide`); `windowsIn` con `winIn`; `windowsOut` con `winOut`; `fade` con `default` (duración `3`). Las animaciones de `border` y `borderangle` permanecen desactivadas (`0`).

---

### 2.3. Perfiles de Rendimiento Escalonado (`hypr/performance.conf`)

[modules/desktop.nix](../../modules/desktop.nix) genera `~/.config/hypr/performance.conf` en tiempo de evaluación de Home Manager en función de `config.mySystem.performanceProfile` (`"low"`, `"balanced"` o `"full"`):

| Parámetro / Efecto | Perfil `low` (Matte Solid) | Perfil `balanced` | Perfil `full` |
| :--- | :--- | :--- | :--- |
| **Hardware objetivo** | Equipos con GPU integrada básica / 4 GB RAM | Equipos gama media (ej. Ryzen 3, 8 GB RAM) | Equipos con holgura gráfica (ej. Ryzen 7, 16 GB RAM) |
| **`general.col.inactive_border`** | `rgba(3a3a3cff)` (contraste sólido visible) | Hereda `rgba(1c1c1eff)` de `hyprland.conf` | Hereda `rgba(1c1c1eff)` de `hyprland.conf` |
| **`decoration.active_opacity` / `inactive_opacity`** | `1.0` / `1.0` (cero alpha blending) | Hereda `1.0` / `0.95` | Hereda `1.0` / `0.95` |
| **`decoration.blur`** | `enabled = false` | `enabled = true`, `size = 6`, `passes = 1` | `enabled = true`, `size = 8`, `passes = 2` |
| **`decoration.shadow.enabled`** | `false` | `false` | `true` |
| **`animations.enabled`** | `no` | `yes` | `yes` |
| **`windowrules-opacity.conf`** | Reemplazado por stub sin reglas (opacidad `1.0` global) | Carga completa de reglas de opacidad | Carga completa de reglas de opacidad |
| **Efectos coordinados en otros módulos** | Waybar `@WAYBAR_BAR_BG@ = rgba(28, 28, 30, 0.96)`, Rofi `@ROFI_MAIN_BG@ = rgba(15, 15, 18, 0.95)`, Alacritty `opacity = 1.0`, `blur = false` | Waybar `0.65`, Rofi `0.78`, Alacritty `opacity = 0.82`, `blur = true` | Waybar `0.65`, Rofi `0.78`, Alacritty `opacity = 0.82`, `blur = true` |

---

### 2.4. Entorno de Hardware por Host (`host-env.conf`) y Fallback de Monitores (`monitors.conf`)

* **`hypr/host-env.conf`**: generado desde `config.mySystem.hyprHostEnv`. Si la lista está vacía, emite un comentario neutro; si contiene entradas en formato `VAR,VALOR`, emite una línea `env = <entrada>` por cada elemento. Permite aislar variables específicas de GPU o driver en `hosts/<host>/` sin alterar `hyprland.conf`.
* **`hypr/monitors.conf`**: [modules/desktop.nix](../../modules/desktop.nix) declara un respaldo mediante `lib.mkDefault`:
  ```ini
  monitor = , preferred, auto, 1
  ```
  Cualquier host que defina su propio `xdg.configFile."hypr/monitors.conf"` sobrescribe este valor automáticamente, mientras que un host nuevo arranca de inmediato en resolución preferida y escala entera `1.0`.

---

## 3. Reglas de Ventanas, Opacidad y Capas

### 3.1. Reglas Funcionales y de Capas (`raw_configs/hypr/windowrules.conf`)

El archivo [raw_configs/hypr/windowrules.conf](../../raw_configs/hypr/windowrules.conf) utiliza la sintaxis de Hyprland v0.53+ (`match:class`, `match:title`, `match:initial_title`, `match:namespace`).

#### Inhibición de Inactividad (`idle_inhibit fullscreen`)

Impide que `hypridle` atenúe o bloquee la pantalla mientras cualquiera de las siguientes clases se encuentre a pantalla completa:

* **Reproductores multimedia**: `celluloid`, `mpv`, `vlc`.
* **Música**: `[Ss]potify`.
* **Navegadores web**: `LibreWolf`, `floorp`, `brave-browser`, `firefox`, `chromium`, `zen`, `vivaldi`.

#### Reglas de Ventanas Especializadas

| Regla / Aplicación | Criterio de Coincidencia (`match:*`) | Comportamiento Declarado |
| :--- | :--- | :--- |
| **`picture_in_picture`** | `match:title = ^([Pp]icture[-\s]?[Ii]n[-\s]?[Pp]icture)(.*)$` | Etiqueta `+picture-in-picture`, `float = true`, `keep_aspect_ratio = true`, `move = (monitor_w*0.73) (monitor_h*0.72)`, `size = (monitor_w*0.25) (monitor_h*0.25)`, `pin = true`. |
| **`pcmanfm-qt`** | `match:class ^(pcmanfm-qt)$` y `match:title` con `Progreso`, `Progress`, `Propiedades`, `Properties`, `Preferencias`, `Preferences`, `Confirmar` o `Confirm` | `float true` solo para diálogos auxiliares; la ventana principal del gestor permanece en mosaico. |
| **`swappy`** | `match:class ^(swappy)$` | `float true` y `center true` para el anotador de capturas. |
| **`blender`** | `match:initial_title ^(Image Editor)$` y `match:class ^(blender)$` | `float true` con tamaño `(monitor_w*0.5) (monitor_h*0.5)`. |
| **Utilidades GTK/Qt y diálogos** | `Signal`, `com.github.rafostar.Clapper`, `app.drey.Warp`, `net.davidotek.pupgui2`, `yad`, `eog`, `io.github.alainm23.planify`, `io.gitlab.theevilskeleton.Upscaler`, `com.github.unrud.VideoDownloader`, `io.gitlab.adhami3310.Impression`, `io.missioncenter.MissionCenter`, títulos `Friends List`, `Steam Settings`, `initial_title` `Ghidra: NO ACTIVE PROJECT` | `float true`. |
| **`zoom`** | `match:class ^(zoom)$` | `tile true` para la ventana principal; excepción `float true` únicamente cuando `match:title` coincide con `Configuraci`, `Settings` o `Preferencias`. |
| **IDEs JetBrains** | `match:class ^(.*jetbrains.*)$` y `match:title ^(win[0-9]+)$` | `no_initial_focus true` para evitar parpadeos y pérdida de foco en menús desplegables y popups de autocompletado. |

#### Manejo de `e-sword.exe` bajo Wine 10 Wayland Nativo

Las aplicaciones Visual Basic 6 bajo Wine generan una ventana propietaria oculta sin título que interfiere con el foco y el mosaico en Wayland. Se resuelve mediante tres reglas diferenciadas por `match:initial_title` y `match:title`:

1. **`esword_vb6_hidden_owner`**: coincide con `match:class = ^(e-sword\.exe)$` y `match:initial_title = ^$` (título inicial vacío). Aplica `float = true`, `no_initial_focus = true` y la envía a `workspace = special:wine-hidden silent`.
2. **`esword_dialogs`**: coincide con `match:class = ^(e-sword\.exe)$` y `match:initial_title = ^(e-Sword)$`. Mantiene los cuadros de diálogo reales en `float = true` y `center = true` en el espacio de trabajo activo.
3. **Ventana principal de estudio**: `match:class ^(e-sword\.exe)$` y `match:title ^(e-Sword - .*)$`. Fuerza `tile true` para operar en pantalla dividida junto con Obsidian u otras ventanas.

#### Reglas de Capas (`layerrule`)

| Namespace (`match:namespace`) | `blur` | `ignore_alpha` | Propósito |
| :--- | :---: | :---: | :--- |
| `rofi` | `true` | `0` | Desenfoque de fondo en el lanzador sin artefactos en bordes transparentes. |
| `notifications` | `true` | `0` | Desenfoque en ventanas emergentes de SwayNC. |
| `swayosd` | `true` | `0` | Desenfoque en la píldora OSD de volumen y brillo. |
| `^(desktop-window-[0-9]+)$` | `true` | `0.1` | Desenfoque con umbral de transparencia mínimo `0.1` en capas de escritorio. |

---

### 3.2. Matriz de Opacidad (`raw_configs/hypr/windowrules-opacity.conf`)

En perfiles `balanced` y `full`, [modules/desktop.nix](../../modules/desktop.nix) enlaza [raw_configs/hypr/windowrules-opacity.conf](../../raw_configs/hypr/windowrules-opacity.conf). Cuando `performanceProfile == "low"`, el módulo reemplaza el enlace por un archivo de texto de una línea de comentario para eliminar por completo el coste de composición alfa en GPU.

| Opacidad Activa / Inactiva | Aplicaciones (`match:class` / `match:initial_title`) | Justificación Visual |
| :---: | :--- | :--- |
| **`1.00` / `1.00`** | `blender` | Fidelidad cromática absoluta en modelado y renderizado 3D. |
| **`0.98` / `0.95`** | `firefox`, `zen`, `brave-browser` | Máxima legibilidad en lectura web y documentación con transparencia mínima. |
| **`0.96` / `0.92`** | `pcmanfm-qt`, `org.kde.dolphin` | Contraste alto en árboles de directorios y miniaturas. |
| **`0.95` / `0.90`** | `nwg-look`, `qt5ct`, `qt6ct`, `kvantummanager`, `org.pulseaudio.pavucontrol`, `blueman-manager`, `nm-applet`, `nm-connection-editor`, `hyprpolkitagent`, `org.freedesktop.impl.portal.desktop.gtk`, `org.freedesktop.impl.portal.desktop.hyprland`, `Clapper`, `Flatseal`, `Cartridges`, `com.obsproject.Studio`, `gnome-boxes`, `vesktop`, `discord`, `WebCord`, `ArmCord`, `com.rtosta.zapzap` / `zapzap`, `Warp`, `ProtonUp-Qt`, `yad`, `Signal`, `planify`, `Upscaler`, `VideoDownloader`, `Impression`, `MissionCenter`, `Warehouse` | Uniformidad en utilidades de sistema, mensajería, portales y herramientas GTK/Qt. |
| **`0.92` / `0.88`** | `[Ss]team`, `steamwebhelper`, `[Ss]potify`, `initial_title` `Spotify Free` / `Spotify Premium` | Translucidez moderada en clientes multimedia y de juegos. |
| **`0.82` / `0.78`** | `Alacritty` | Integración con el fondo desenfocado en terminal (alineado con `window.opacity = 0.82` en [modules/apps.nix](../../modules/apps.nix)). |

---

## 4. Inactividad, Bloqueo y Fondos de Pantalla

### 4.1. Gestor de Inactividad (`raw_configs/hypr/hypridle.conf`)

El archivo [raw_configs/hypr/hypridle.conf](../../raw_configs/hypr/hypridle.conf) coordina la política energética y de seguridad por inactividad respetando inhibiciones de aplicaciones (`ignore_dbus_inhibit = false`, `ignore_systemd_inhibit = false`).

#### Bloque `general`

* `lock_cmd = pidof hyprlock || hyprlock`: evita lanzar instancias duplicadas de la pantalla de bloqueo al invocar `loginctl lock-session`.
* `unlock_cmd = pkill -USR1 hyprlock`: desbloquea mediante señal `USR1` cuando `loginctl unlock-session` lo solicita.
* `before_sleep_cmd`: verifica la existencia de `/sys/class/leds/dell::kbd_backlight` y apaga el LED del teclado (`brightnessctl --device=dell::kbd_backlight set 0`) antes de suspender.
* `after_sleep_cmd`: ejecuta `~/.local/bin/set-kbd-backlight-half.sh` al reanudar.

#### Temporizadores (`listener`)

| Timeout | Acción `on-timeout` | Acción `on-resume` | Objetivo Operativo |
| :---: | :--- | :--- | :--- |
| **`300s` (5 min)** | Si existe `/sys/class/leds/dell::kbd_backlight`, ejecuta `brightnessctl -d dell::kbd_backlight set 0` | `~/.local/bin/set-kbd-backlight-half.sh` | Ahorro de batería apagando la retroiluminación del teclado Dell. |
| **`840s` (14 min)** | `brightnessctl -s && brightnessctl s 1%` | `brightnessctl -r` | Guarda el brillo actual y atenúa el panel al 1% como aviso previo al bloqueo. |
| **`900s` (15 min)** | `loginctl lock-session` | — | Bloquea la sesión ejecutando `hyprlock` antes de apagar la salida de vídeo. |
| **`960s` (16 min)** | `hyprctl dispatch dpms off` | `hyprctl dispatch dpms on` | Apaga el panel vía DPMS un minuto después del bloqueo. |
| **`1500s` (25 min)** | `systemctl poweroff --no-wall` | — | Apagado completo del sistema tras inactividad prolongada. |

---

### 4.2. Pantalla de Bloqueo (`raw_configs/hypr/hyprlock.conf`) y Delegación al Nivel 1

> [!IMPORTANT]
> Tanto `hyprlock` como `hypridle` se instalan deliberadamente en el **Nivel 1 (paquetes `.deb` de Debian)** y no en `home.packages` de Nix. La razón es arquitectónica: `hyprlock` requiere integración nativa con el stack **PAM** del sistema operativo (`/etc/pam.d/hyprlock`) y sus módulos compartidos del host para validar contraseñas de usuario local sin conflictos de librerías dinámicas `libpam` aisladas en `/nix/store/`.

Configuración visual en [raw_configs/hypr/hyprlock.conf](../../raw_configs/hypr/hyprlock.conf):

* **`background`**: utiliza `~/.config/hypr/wallpaper_real.png` en todos los monitores (`monitor =`), con `blur_passes = 3`, `blur_size = 8`, `noise = 0.0117`, `contrast = 0.8916`, `brightness = 0.8172`, `vibrancy = 0.1696` y `vibrancy_darkness = 0.0`.
* **Reloj (`label`)**: ejecuta `/usr/bin/date +"%H:%M"` cada 1000 ms, tipografía `JetBrainsMono Nerd Font Bold` a `90pt`, color `rgba(245, 245, 247, 0.95)`, posición centrada `0, 150`.
* **Fecha (`label`)**: ejecuta `/usr/bin/date +"%A, %d de %B de %Y"` cada 1000 ms, tipografía `Cantarell` a `20pt`, color `rgba(142, 142, 147, 0.90)`, posición centrada `0, 70`.
* **Campo de contraseña (`input-field`)**: dimensiones `260x48`, `outline_thickness = 2`, `rounding = -1` (píldora completa), posición `0, -50`, `fade_on_empty = true` (`fade_timeout = 1000`), texto guía `Introduce tu contraseña...`, borde activo `rgba(10, 132, 255, 0.8)`, fondo `rgba(28, 28, 30, 0.85)`, verificación `rgb(48, 209, 88)` y fallo `rgb(255, 69, 58)` mostrando `$FAIL ($ATTEMPTS)`.

---

### 4.3. Gestor de Fondos de Pantalla (`raw_configs/hypr/hyprpaper.conf`)

El archivo [raw_configs/hypr/hyprpaper.conf](../../raw_configs/hypr/hyprpaper.conf) habilita control en tiempo de ejecución y desactiva el texto de bienvenida:

* `ipc = true`
* `splash = false`
* Dos bloques `wallpaper` con `path = ~/.config/hypr/wallpaper.png` y `fit_mode = cover`: uno explícito para el panel interno (`monitor = eDP-1`) y un bloque de respaldo (`monitor =`) que cubre cualquier monitor externo conectado dinámicamente.

---

## 5. Portales XDG, Servicios Systemd de Usuario y Componentes Auxiliares

### 5.1. Portales XDG (`raw_configs/xdg-desktop-portal/portals.conf`)

Enlazado en `~/.config/xdg-desktop-portal/portals.conf` desde [modules/desktop.nix](../../modules/desktop.nix):

```ini
[preferred]
default=hyprland;gtk
org.freedesktop.impl.portal.Screenshot=hyprland
org.freedesktop.impl.portal.ScreenCast=hyprland
```

Esta precedencia garantiza que las capturas de pantalla y el uso compartido de pantalla/ventanas (Wayland PipeWire ScreenCast en navegadores, OBS o Zoom) sean atendidos por `xdg-desktop-portal-hyprland`, delegando selectores de archivo y preferencias GTK a `xdg-desktop-portal-gtk` como respaldo.

---

### 5.2. Catálogo de Unidades Systemd de Usuario

Las unidades de usuario declaradas en [modules/desktop.nix](../../modules/desktop.nix) y [modules/apps.nix](../../modules/apps.nix) se coordinan alrededor de `hyprland-session.target` y `graphical-session.target`:

| Unidad Systemd de Usuario | Módulo Nix | Tipo / Configuración Clave | Dependencias y Activación |
| :--- | :--- | :--- | :--- |
| **`hyprland-session.target`** | [modules/desktop.nix](../../modules/desktop.nix) | Target de sesión compositor. Precarga `gvfs-udisks2-volume-monitor.service` en el login para evitar bloqueos D-Bus al abrir diálogos de archivo. | `BindsTo = graphical-session.target`; `Wants = graphical-session-pre.target, gvfs-udisks2-volume-monitor.service`; `After = graphical-session-pre.target`. |
| **`swaync.service`** | [modules/desktop.nix](../../modules/desktop.nix) | `services.swaync.enable = true`. Demonio D-Bus de notificaciones y Centro de Control con `settings` y `style` parametrizados por host. | Gestionado por Home Manager bajo `graphical-session.target`. |
| **`swayosd.service`** | [modules/desktop.nix](../../modules/desktop.nix) | `services.swayosd.enable = true`. Indicador OSD en pantalla para volumen y brillo. | Gestionado por Home Manager bajo `graphical-session.target`. |
| **`wlsunset.service`** | [modules/desktop.nix](../../modules/desktop.nix) | `services.wlsunset.enable = true`. Filtro de luz azul: `sunset = "18:30"`, `sunrise = "01:45"`, `temperature.day = 6500`, `temperature.night = 3500`, `gamma = "0.9"`. | Gestionado por Home Manager bajo `graphical-session.target`. |
| **`hyprshell.service`** | [modules/desktop.nix](../../modules/desktop.nix) | `ExecStart = hyprshell run`, `Restart = on-failure`, `RestartSec = 2`. Selector de ventanas `Alt+Tab`. | `PartOf`, `After` y `WantedBy = graphical-session.target`. |
| **`kbd-backlight.service`** | [modules/desktop.nix](../../modules/desktop.nix) | `Type = oneshot`, `RemainAfterExit = true`, `ConditionPathExists = /sys/class/leds/dell::kbd_backlight`. Ejecuta `~/.local/bin/set-kbd-backlight-half.sh` al 50%. | `After` y `WantedBy = graphical-session.target`. Omitido silenciosamente en hardware no Dell. |
| **`rclone-gdrive.service`** | [modules/apps.nix](../../modules/apps.nix) | `Type = notify`. `ExecCondition` comprueba remoto `gdrive:`. Monta FUSE en `~/.local/share/gdrive` (subdirectorio oculto `/.` para evitar sondeos síncronos de GVFS/GVolumeMonitor) con `--vfs-cache-mode full` (15 GB, 72 h) y crea symlink `~/Drive`. `Restart = on-failure` (`10s`). | `PartOf`, `After` y `WantedBy = graphical-session.target`. |
| **`filter-chain.service`** (enmascarado) | [modules/desktop.nix](../../modules/desktop.nix) | `xdg.configFile."systemd/user/filter-chain.service".source = mkOutOfStoreSymlink "/dev/null"`. | Deshabilita la unidad PipeWire `filter-chain` cuando no existen filtros de audio personalizados. |

---

### 5.3. Componentes Auxiliares de Escritorio

#### Hyprshell (`raw_configs/hyprshell/`)

* [raw_configs/hyprshell/config.toml](../../raw_configs/hyprshell/config.toml): esquema `version = 4`, activa `[windows.switch]` con `key = "Tab"`, `modifier = "alt"` y `filter_by = []`.
* [raw_configs/hyprshell/styles.css](../../raw_configs/hyprshell/styles.css): tema oscuro translúcido parametrizado con `@HYPRSHELL_FONT_SIZE@` desde `config.mySystem.hyprshellFontSize`.

> [!WARNING]
> **Compatibilidad de versión (`hyprshell` vs Hyprland de Debian):** `hyprshell >= 4.10.11` elimina el fallback de sintaxis legacy y exige `Hyprland >= 0.57.0` (soporte `eval` del gestor Lua). Mientras Debian `trixie-backports` provea `Hyprland 0.55.2`, `flake.lock` debe mantenerse fijado en la revisión que provee `hyprshell 4.10.8`. Antes de ejecutar `nix flake update`, verificar `apt-cache policy hyprland`.

#### SwayNC (`raw_configs/swaync/`)

* [raw_configs/swaync/config.json](../../raw_configs/swaync/config.json): posicionado en esquina superior derecha (`layer = "overlay"`), timeouts `10s` (normal), `5s` (baja) y `0` (crítica persistente), soporte 2FA y respuestas en línea. Parametrizado mediante `@SWAYNC_WIDTH@`, `@SWAYNC_HEIGHT@`, `@SWAYNC_NOTIFICATION_WIDTH@` y `@SWAYNC_ICON_SIZE@`. Incluye widgets `title`, `dnd`, `notifications`, `volume`, `backlight` y `buttons-grid` con accesos directos a `~/.config/hypr/toggle_sunset.sh` ("Modo Noche") y `hyprlock` ("Bloquear").
* [raw_configs/swaync/style.css](../../raw_configs/swaync/style.css): hoja de estilos monocroma oscura parametrizada con `@SWAYNC_TITLE_SIZE@`, `@SWAYNC_SUMMARY_SIZE@` y `@SWAYNC_BODY_SIZE@`.

#### SwayOSD (`raw_configs/swayosd/`)

* [raw_configs/swayosd/style.css](../../raw_configs/swayosd/style.css): contenedor en formato píldora (`border-radius: 999px`) con fondo `rgba(28, 28, 30, 0.95)`, parametrizado con `@SWAYOSD_FONT_SIZE@` y `@SWAYOSD_PADDING@`.

#### Wlogout (`raw_configs/wlogout/`)

Enlazado íntegramente como directorio desde [modules/desktop.nix](../../modules/desktop.nix). Dispone de dos distribuciones y dos hojas de estilo:

* [raw_configs/wlogout/layout_1](../../raw_configs/wlogout/layout_1): 6 acciones (`lock` [`l`], `logout` [`e`], `suspend` [`u`], `shutdown` [`s`], `hibernate` [`h`], `reboot` [`r`]).
* [raw_configs/wlogout/layout_2](../../raw_configs/wlogout/layout_2): variante compacta de 4 acciones (`lock`, `logout`, `shutdown`, `reboot`).
* [raw_configs/wlogout/style_1.css](../../raw_configs/wlogout/style_1.css) y [raw_configs/wlogout/style_2.css](../../raw_configs/wlogout/style_2.css): plantillas CSS expandidas en tiempo de ejecución por el script lanzador (`${fntSize}`, `${BtnCol}`, `${active_rad}`, `${button_rad}`, `${mgn}`, `${hvr}`).

> [!WARNING]
> **Observación técnica sobre divergencia de variables CSS en `wlogout` y `waybar/theme.css`:** tanto [raw_configs/wlogout/style_1.css](../../raw_configs/wlogout/style_1.css) como [raw_configs/wlogout/style_2.css](../../raw_configs/wlogout/style_2.css) importan `@import "$HOME/.config/waybar/theme.css";` y referencian las variables `@main-bg`, `@wb-act-bg` y `@wb-hvr-bg`. Sin embargo, el archivo [raw_configs/waybar/theme.css](../../raw_configs/waybar/theme.css) actual define `@bar-bg`, `@active-bg` y `@hover-bg` (además de `@text-main`, `@text-muted` y los acentos `@apple-*`), pero no declara `@main-bg`, `@wb-act-bg` ni `@wb-hvr-bg`. Como consecuencia, GTK CSS no resuelve esos tres colores heredados salvo que se alineen los nombres de variables entre ambos archivos.

#### Swappy (`~/.config/swappy/config`)

Generado inline en [modules/desktop.nix](../../modules/desktop.nix) sin plantilla externa:

| Clave | Valor Generado |
| :--- | :--- |
| `save_dir` | `${config.home.homeDirectory}/Imágenes/Capturas` |
| `save_filename_format` | `Captura_%Y-%m-%d_%H-%M-%S.png` |
| `show_panel` | `false` |
| `line_size` | `4` |
| `text_size` | `18` |
| `text_font` | `JetBrainsMono Nerd Font` |
| `paint_mode` | `brush` |
| `early_exit` | `true` |
| `fill_shape` | `false` |

---

## 6. Navegación

* **[Volver al Catálogo Maestro de Documentación](../00-indice-general.md)**
