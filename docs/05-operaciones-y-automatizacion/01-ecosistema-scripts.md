# 05.1 — Ecosistema de Scripts y Utilidades de Usuario

Este documento describe la arquitectura, dependencias y uso operativo de los scripts y utilidades personalizados enlazados a `~/.local/bin/` mediante [modules/scripts.nix](../../modules/scripts.nix).

---

## 1. Integración con Google Drive (Rclone)

El entorno implementa un **modelo híbrido de dos capas** para gestionar Google Drive entre múltiples equipos:

### Capa 1: Disco Virtual On-Demand (`~/Drive` vía FUSE Aislado)
* **Servicio:** `rclone-gdrive.service` (Systemd de usuario en [modules/apps.nix](../../modules/apps.nix)) con `Type=notify` (systemd solo marca el servicio como `active` cuando el montaje FUSE está operativo) y desmontaje preventivo `-/usr/bin/fusermount3 -u -z %h/.local/share/gdrive` en `ExecStartPre` para limpiar puntos de montaje huérfanos tras cortes.
* **Arquitectura de Aislamiento XDG:** Para evitar que GVFS (`gvfs-udisks2-volume-monitor`) sondee la API de Google Drive buscando archivos `autorun.inf` o `bdmv` y bloquee D-Bus durante 25 segundos al abrir exploradores o diálogos de archivo, el punto de montaje real reside en un subdirectorio XDG oculto: `%h/.local/share/gdrive`.
* **Symlink Transparente:** Se expone de forma automática hacia `%h/Drive` (`~/Drive`) para paridad con terminales y scripts.
* **Resiliencia VFS y Emulación de Cuota:**
  * `--vfs-disk-space-total-size 5T`: Emula un tamaño estático para responder localmente las llamadas al sistema `statfs()`/`statvfs()` de Linux sin consultar la cuota remota por HTTP.
  * `--vfs-cache-mode full` con límite de 15 GB y expiración de 72h.
  * `--attr-timeout 10m` y `--dir-cache-time 72h` para caching agresivo de metadatos en memoria.
  * `--daemon-timeout 5s`, `--timeout 10s` y `--contimeout 5s` para desconexión controlada ante caídas de red o rate-limits de Google Drive, evitando que el kernel FUSE retenga procesos en estado D bloqueante al listar directorios.
* **Aliases en Zsh:** `drive` o `gdrive` para navegar directamente a `$HOME/Drive`.

### Capa 2: Gestor Modular de Sincronización Offline (`syncro`)
* **Ubicación del Script:** [raw_configs/scripts/syncro](../../raw_configs/scripts/syncro).
* **Definición Declarativa de Carpetas:** [raw_configs/rclone/syncro-targets.conf](../../raw_configs/rclone/syncro-targets.conf) (enlazado a `~/.config/rclone/syncro-targets.conf`).
* **Filtros Antiduplicados y Exclusiones:** [raw_configs/rclone/syncro-filters.txt](../../raw_configs/rclone/syncro-filters.txt) (enlazado a `~/.config/rclone/syncro-filters.txt`).
* **Objetivo:** Sincronización bidireccional para carpetas que requieren disponibilidad local completa sin conexión a internet (por ejemplo, bóveda de Obsidian y material académico).
* **Mecanismos de Resiliencia:**
  * Bloqueo contra concurrencia con `flock` para evitar colisiones de base de datos entre procesos.
  * Formato de targets modular: `ALIAS|REMOTO_DRIVE|RUTA_LOCAL` con expansión segura de rutas en Bash (sin `eval`).
  * Recuperación automática ante microcortes de red mediante `--resilient --recover` en `rclone bisync`.
  * Verificación en `syncro --status` tanto del punto de montaje real (`~/.local/share/gdrive`) como de la integridad del symlink `~/Drive`.
  * Filtros automáticos mediante `--filter-from syncro-filters.txt`.

#### Targets Activos (`syncro-targets.conf`)

| Alias | Remoto en Google Drive | Ruta Local | Propósito |
| :--- | :--- | :--- | :--- |
| `obsidian` | `gdrive:Documents/Vida de Jorge` | `$HOME/Documentos/Vida de Jorge` | Bóveda principal de Obsidian (notas personales y de estudio) |
| `meditaciones` | `gdrive:Documents/Meditaciones sobre los Evangelios Juan` | `$HOME/Documentos/Meditaciones sobre los Evangelios Juan` | Meditaciones y textos expositivos |
| `ube` | `gdrive:UBE` | `$HOME/UBE` | Documentación y entregables de la Universidad Bolivariana del Ecuador |

### Prevención de Conflictos y Duplicados Multidispositivo (Obsidian + Linux / Windows / Android)
Cuando se sincroniza una bóveda de Obsidian entre **Linux** (con `syncro`), **Windows** (con Google Drive oficial) y **Android** (con FolderSync), el origen habitual de duplicados y archivos `.conflict` no son las notas Markdown, sino el archivo de estado de interfaz `.obsidian/workspace.json`.

Cada sistema operativo tiene dimensiones de pantalla, ventanas abiertas y posiciones de cursor incompatibles. Si este archivo se sincroniza entre dispositivos al mismo tiempo, los clientes detectan modificaciones concurrentes y generan copias redundantes (`workspace.json.conflict1`, etc.).

Para eliminar la causa raíz, [raw_configs/rclone/syncro-filters.txt](../../raw_configs/rclone/syncro-filters.txt) aplica las siguientes reglas de exclusión:
1. `- .obsidian/workspace*.json`, `- .obsidian/workspace-mobile.json` y `- .obsidian/cache/**`: Cada equipo conserva su disposición de pestañas local y excluye cachés volátiles de indexación.
2. `- .trash/**`: Evita sincronizar la papelera local de Obsidian.
3. `- *.conflict*`, `- *.conflict[0-9]*` y `- *.sync-conflict-*`: Excluye copias residuales de conflictos generadas por clientes externos.
4. `- Thumbs.db`, `- desktop.ini`, `- .DS_Store` y `- ._*`: Filtra archivos de sistema y metadatos generados por Windows y macOS.
5. `- ~$*.docx`, `- ~$*.pptx` y `- ~$*.xlsx`: Excluye archivos de bloqueo temporal de suites ofimáticas para evitar colisiones en la nube.
6. `- __pycache__/**` y `- .venv/**`: Evita sincronizar cachés de Python y entornos virtuales locales.
7. `- .git/**`: Excluye bases de datos y objetos Git locales para evitar corrupción al sincronizar con Drive.

* **Comandos Operativos:**
  ```bash
  # Sincronizar todos los targets configurados:
  syncro

  # Sincronizar un target especifico (ej. obsidian, meditaciones o ube):
  syncro obsidian
  syncro ube

  # Listar targets configurados y rutas locales:
  syncro --list

  # Consultar estado de conectividad y montaje de Drive:
  syncro --status

  # Inicializar nuevo equipo o forzar resincronizacion en caso de conflicto estructural:
  syncro obsidian --resync
  syncro ube --resync
  ```

### Inicialización en Equipos Nuevos y Protección de Directorios Vacíos
`rclone bisync` incorpora un mecanismo de seguridad por diseño (*Empty Directory Safety Check*):
* **Causa Raíz del Error al Iniciar:** Si una carpeta local se crea vacía (por ejemplo, al clonar la configuración o añadir un nuevo target como `$HOME/UBE` en una laptop secundaria), `bisync` aborta preventivamente con el mensaje:
  ```text
  ERROR: Path2 is empty, aborting...
  ```
  Esto previene que una carpeta local vacía sea interpretada erróneamente como la eliminación masiva de todos los archivos existentes en Google Drive.
* **Procedimiento Operativo Obligatorio:** En la primera sincronización de cualquier target recién configurado o en una máquina donde el directorio local aún no tiene archivos, es obligatorio ejecutar:
  ```bash
  syncro <alias> --resync
  ```
  Esto construye la base de datos de listados (`listings`) sin interpretar la disparidad como un borrado masivo y descarga todo el contenido remoto de forma segura.

* **Cómo agregar nuevas carpetas a sincronizar:**
  Añadir una nueva línea a [raw_configs/rclone/syncro-targets.conf](../../raw_configs/rclone/syncro-targets.conf) siguiendo el formato `ALIAS|REMOTO_DRIVE|RUTA_LOCAL`:
  ```text
  ube|gdrive:UBE|$HOME/UBE
  ```

---

## 2. Rotación Dinámica de Pantalla (`hypr-rotate`)

* **Ubicación:** [raw_configs/scripts/hypr-rotate](../../raw_configs/scripts/hypr-rotate)
* **Objetivo:** Rotar la orientación de la pantalla de la laptop sobre la marcha (ideal para lectura de documentos largos o visualización vertical de código).
* **Parámetros Soportados:** `normal (0°)`, `left (90°)`, `inverted (180°)`, `right (270°)`, `toggle`.
* **Mecanismo:**
  1. Detecta dinámicamente el monitor interno activo (`eDP-1`) mediante `hyprctl monitors -j | jq`.
  2. Aplica la transformación de matriz de pantalla preservando la escala nativa del monitor.
  3. Reinicia automáticamente la barra superior Waybar para adaptar su orientación y dimensiones.
  4. Envía una notificación OSD en pantalla con el nuevo estado.
* **Atajo Rápido en Hyprland:** **`Alt + R`**.

---

## 3. Selector de Libros de Estudio (`selector-libros.sh`)

* **Ubicación:** [raw_configs/scripts/selector-libros.sh](../../raw_configs/scripts/selector-libros.sh)
* **Objetivo:** Abrir libros, guías técnicas y documentos de estudio en el visor **Sioyek**.
* **Integración:** Lanza un menú fullscreen en Rofi ([books.rasi](../../raw_configs/rofi/books.rasi)) con 5 pestañas fijas (`Todos`, `Recientes`, `Libros`, `Cristianos`, `Categorías`) para evitar desbordamiento horizontal. La pestaña `Categorías` lista todas las subcarpetas numeradas con conteo de libros y soporta navegación *drill-down* en la misma ventana (`Enter` entra a la categoría, `Volver a Categorías` regresa). Consulta dinámicamente `reserved[0]` del monitor enfocado vía `hyprctl monitors -j` para compensar márgenes reservados (`addreserved`) sin desplazar monitores externos.
* **Atajo en Hyprland:** **`Super + L`**.

---

## 4. Control de Ventanas en Mosaico (`hypr-window-mosaic.sh`)

* **Ubicación:** [raw_configs/scripts/hypr-window-mosaic.sh](../../raw_configs/scripts/hypr-window-mosaic.sh)
* **Objetivo:** Reposicionar la ventana activa en cuadrantes y mitades exactas sin depender del mouse:
  * `Super + Alt + 1`: Mitad izquierda
  * `Super + Alt + 2`: Mitad derecha
  * `Super + Alt + 3`: Mitad superior
  * `Super + Alt + 4`: Mitad inferior
  * `Super + Alt + 5`: Esquina inferior
  * `Super + Alt + 0`: Centrado en pantalla
  * `Super + Alt + T`: Alternar modo tiled / flotante

---

## 5. Wrappers Declarativos de Lanzamiento (`rofi-launcher` y `brave-browser`)

* **Ubicación:** Generados por [modules/scripts.nix](../../modules/scripts.nix) en `~/.local/bin/rofi-launcher` y `~/.local/bin/brave-browser`.
* **`rofi-launcher`:** Alterna el lanzador fullscreen de aplicaciones ([launcher.rasi](../../raw_configs/rofi/launcher.rasi)) desde `Super + Space` y `custom/launcher` de Waybar. Consulta `reserved[0]` del monitor activo mediante `hyprctl monitors -j` y aplica `-theme-str "window { padding: 0px 0px 0px <reserved_left>px; }"` cuando existe margen reservado (como los 228px de `eDP-1` en `jorge-secundaria`), manteniendo centrado el lanzador en monitores externos sin `addreserved`.
* **`brave-browser`:** Lee automáticamente todas las opciones y flags declarados en `~/.config/brave-flags.conf` (incluyendo aceleración VA-API por GPU y el factor de escala por host `--force-device-scale-factor`) y los pasa de forma transparente al binario del navegador `/usr/bin/brave-browser-stable`.

---

## 6. Wrapper y Patrón Raise or Launch para Zoom (`zoom`)

* **Ubicación:** Generado por [modules/scripts.nix](../../modules/scripts.nix) hacia `~/.local/bin/zoom`.
* **Mecanismos de Ingeniería:**
  1. **Patrón Raise or Launch en Hyprland:** Si se invoca sin argumentos y ya existe una ventana activa con clase `zoom`, utiliza `hyprctl dispatch focuswindow class:^zoom$` para enfocarla directamente, evitando ventanas duplicadas innecesarias.
  2. **Compatibilidad de Reuniones:** Si se recibe un enlace de unión (`zoommtg://...`) o no hay ventanas previas, despacha directamente al binario nativo `/usr/bin/zoom`.
  3. **Purga de Variables de Tema Qt:** Ejecuta bajo `env -u QT_STYLE_OVERRIDE -u QT_QPA_PLATFORMTHEME -u QT_PLUGIN_PATH` para prevenir pantallas negras causadas por temas globales incompatibles con el Qt empaquetado de Zoom.

---

## 7. Wrapper Declarativo para ZapZap / WhatsApp (`zapzap`)

* **Ubicación:** Generado por [modules/scripts.nix](../../modules/scripts.nix) hacia `~/.local/bin/zapzap`.
* **Propósito:** Encapsula la ejecución del contenedor Flatpak implementando control estricto de instancia única (*Raise or Launch*):
  1. **Patrón Raise or Launch en Hyprland:** Si se invoca sin argumentos (o con argumentos vacíos/placeholders de lanzador como `%u`) y ya existe una ventana activa con clase `com.rtosta.zapzap` o `zapzap`, enfoca directamente la ventana existente (`hyprctl dispatch focuswindow`) y finaliza.
  2. **Prevención de Agotamiento de Recursos:** Erradica el lanzamiento accidental de múltiples instancias de Flatpak en paralelo, evitando que los motores Chromium/QtWebEngine consuman gigabytes redundantes de RAM y bloqueen los núcleos de CPU.
  3. **Sobrescritura Declarativa del Lanzador XDG:** [modules/apps.nix](../../modules/apps.nix) declara `~/.local/share/applications/com.rtosta.zapzap.desktop` apuntando directamente a `~/.local/bin/zapzap`, garantizando que aperturas desde Rofi, enlaces MIME (`whatsapp://`) o atajos respeten siempre el wrapper de instancia única.

---

## 8. Wrapper Operativo de Despliegue (`switch`)

* **Ubicación:** [switch](../../switch) en la raíz del repositorio.
* **Propósito:** Automatiza la aplicación de perfiles de Home Manager resolviendo dinámicamente el hostname de la máquina y blindando la ejecución:
  1. **Resolución Automática:** Detecta `$(hostname)` y resuelve el target `jorge@<hostname>`.
  2. **Validación Preventiva:** Verifica si existe la carpeta correspondiente dentro de `hosts/`. Si no existe, muestra los hosts válidos disponibles y aborta antes de evaluar el Flake.
  3. **Auto-fallback en Bootstrapping:** Si el comando `home-manager` no se encuentra en el `PATH` del usuario (típico en la primera instalación de una laptop), delega automáticamente a `nix run github:nix-community/home-manager -- switch --flake ...` para que el usuario no tenga que memorizar comandos complejos.

---

## 9. Wrapper Declarativo para Steam y Proton (`steam`)

* **Ubicación:** Generado por [modules/scripts.nix](../../modules/scripts.nix) hacia `~/.local/bin/steam`.
* **Propósito:** Automatiza la configuración del cliente Steam nativo de Debian en Wayland:
  1. **Guard Defensivo Multi-Host:** Verifica `[ -x /usr/games/steam ]` al inicio; en equipos ligeros sin Steam instalado aborta con un mensaje claro indicando `sudo bash ~/dotfiles/setup/instalar.sh --only steam`.
  2. **Configuración de Idioma:** Asegura automáticamente el idioma español en `~/.steam/registry.vdf`.
  3. **Resolución Dinámica de Configuración:** Detecta dinámicamente la ubicación de `config.vdf` tanto en rutas estándar XDG (`~/.local/share/Steam/config/config.vdf`) como en rutas retrocompatibles de Valve (`~/.steam/root`, `~/.steam/debian-installation`).
  4. **Inyección Global de Proton 9.0:** Configura `SteamPlay = 1`, `EnableSteamDesktopPlay = 1` y asigna `CompatToolMapping` con `proton_9` para habilitar la ejecución de todos los juegos de Windows en Linux sin requerir configuración manual por juego.
  5. **Despacho:** Ejecuta de forma transparente el binario del sistema `/usr/games/steam "$@"`.

---

## 10. Sincronizador Preventivo de Sioyek (`sioyek`)

* **Ubicación:** [raw_configs/scripts/sioyek](../../raw_configs/scripts/sioyek) enlazado a `~/.local/bin/sioyek`.
* **Causa Raíz que Resuelve:** Sioyek no valida `mtime` sobre archivos PDF sobreescritos en la misma ruta dentro de su base SQLite `local.db`, lo que puede desencadenar `SIGSEGV` en MuPDF al restaurar coordenadas de scroll huérfanas.
* **Funcionamiento:** Antes de lanzar el binario real, invalida en `<2 ms` las entradas obsoletas mediante Python y cede la ejecución *in-place* con `os.execv`.

---

## 11. Wrapper Nativo Wayland para e-Sword (`esword`)

* **Ubicación:** Generado por [modules/scripts.nix](../../modules/scripts.nix) hacia `~/.local/bin/esword`.
* **Funcionamiento:** Aplica el patrón *Raise or Launch* en Hyprland, fija `WINEPREFIX=~/.wine-esword` (`WINEARCH=win32`) y ejecuta con `env -u DISPLAY` para forzar `winewayland.drv` nativo (evitando el bucle XWayland `recvmsg EAGAIN`).

---

## 12. Utilidades de Sesión y Retroiluminación de Teclado

* **[lockscreen-splash.sh](../../raw_configs/scripts/lockscreen-splash.sh):** Script auxiliar para generación/visualización de pantalla de bloqueo.
* **[check-kbd-backlight-boot.sh](../../raw_configs/scripts/check-kbd-backlight-boot.sh)** y **[set-kbd-backlight-half.sh](../../raw_configs/scripts/set-kbd-backlight-half.sh):** Control de retroiluminación del teclado en laptops Dell (verificación de arranque y ajuste al 50%, ejecutado declarativamente por `systemd.user.services.kbd-backlight` en [modules/desktop.nix](../../modules/desktop.nix) con `ConditionPathExists=/sys/class/leds/dell::kbd_backlight`).

---

## 13. Control de Acceso SSH (`ssh-ctl`)

* **Ubicación:** [raw_configs/scripts/ssh-ctl](../../raw_configs/scripts/ssh-ctl) enlazado a `~/.local/bin/ssh-ctl`.
* **Propósito:** Administrar el servidor SSH local en un comando sin perder la capacidad de rescate ante fallos gráficos o de pantalla:
  * `ssh-ctl` / `ssh-ctl status`: muestra el estado actual (`active`/`enabled`) y los comandos `ssh jorge@<IP>` listos para todas las interfaces IPv4 activas.
  * `ssh-ctl on`: valida `sshd -t`, habilita al arranque y enciende `ssh.service`.
  * `ssh-ctl off`: detiene `ssh.service` en la sesión actual (recomendado en Wi-Fi públicas), manteniendo `enabled` al arranque como vía de rescate tras reinicio.
  * `ssh-ctl disable`: detiene y deshabilita `ssh.service` de forma persistente.
  * `ssh-ctl toggle`: alterna entre encendido y apagado en la sesión actual.

---

## 14. Control de Cliente VPN WireGuard (`vpn-ctl`)

* **Ubicación:** [raw_configs/scripts/vpn-ctl](../../raw_configs/scripts/vpn-ctl) enlazado a `~/.local/bin/vpn-ctl`.
* **Propósito:** Gestionar el túnel WireGuard `wg0` sin versionar perfiles ni claves privadas en el repositorio, e integrar su estado en el módulo `custom/vpn` de Waybar:
  * `vpn-ctl` / `vpn-ctl status [--ip]`: muestra estado de `wg0`, arranque automático (`wg-quick@wg0.service`), IPs asignadas, DNS en `/etc/resolv.conf` y, con `--ip`, la dirección IPv4 pública de salida.
  * `vpn-ctl on` / `off` / `toggle`: levanta, detiene o alterna `wg0` vía `wg-quick` y envía `RTMIN+8` a Waybar para refresco inmediato.
  * `vpn-ctl enable` / `disable`: habilita o deshabilita el arranque automático con `wg-quick@wg0.service`.
  * `vpn-ctl import <archivo.conf>`: valida secciones y claves (`[Interface]`, `[Peer]`, `PrivateKey`, `PublicKey`), respalda `/etc/wireguard/wg0.conf` si existe, instala el nuevo perfil con permisos `0600` (`root:root`) y destruye el archivo temporal con `shred -u`.
  * `vpn-ctl waybar`: lee `/sys/class/net/wg0` sin privilegios de `root` y devuelve JSON para Waybar (visible en verde solo cuando `wg0` está activa).

---

## 15. Scripts Internos de Hyprland (`~/.config/hypr/`)

Además de las utilidades en `~/.local/bin/`, [modules/desktop.nix](../../modules/desktop.nix) enlaza 13 scripts internos de Hyprland bajo `~/.config/hypr/` y `~/.config/hypr/scripts/` para gestionar barra de estado, filtro de luz azul, capturas, selectores Rofi, menú de sesión y consulta de atajos.

| Script | Argumentos / Modos | Dependencias | Función y Notas Técnicas |
| :--- | :--- | :--- | :--- |
| [start_waybar.sh](../../raw_configs/hypr/start_waybar.sh) | Ninguno | `hyprctl`, `jq`, `waybar`, `pkill`, `pgrep` | Detiene instancias previas (`waybar` y `.waybar-wrapped`), inyecta `LOCALE_ARCHIVE` (sustituido por Nix en `modules/desktop.nix`) y selecciona `~/.config/waybar/config_vertical.json` cuando `transform` es `1` o `3`, o `config.json` en orientación horizontal. |
| [toggle_sunset.sh](../../raw_configs/hypr/toggle_sunset.sh) | Ninguno | `systemctl`, `wlsunset`, `pgrep`, `pkill`, `notify-send` | Alterna el filtro de luz azul (`wlsunset.service` de usuario) entre modo diurno (`6500K`) y nocturno (`3500K`, gamma `0.9`). Incluye fallback a ejecución directa de `wlsunset` si la unidad systemd no está disponible. Invocado por `Super + Shift + N`. |
| [brightnesscontrol.sh](../../raw_configs/hypr/scripts/brightnesscontrol.sh) | `<i\|d\|q> [step]` (`step` por defecto `5`, env `BRIGHTNESS_STEPS`) | `brightnessctl`, `notify-send` | Controla el brillo de pantalla (`i` subir, `d` bajar, `q` modo silencioso) con notificación de porcentaje y barra visual. Permanece disponible como utilidad CLI aunque [keybindings.conf](../../raw_configs/hypr/keybindings.conf) delega las teclas de brillo a `swayosd-client`. |
| [change_wallpaper.sh](../../raw_configs/hypr/scripts/change_wallpaper.sh) | Ninguno | `find`, `readlink`, `ln`, `pkill`, `hyprpaper`, `notify-send` | Recorre cíclicamente las imágenes (`.png`, `.jpg`, `.jpeg`) en `$HOME/Imágenes/Fondos`, actualiza el enlace simbólico `$HOME/.config/hypr/wallpaper_real.png` (respaldando como `.bak` si existía un archivo físico) y reinicia `hyprpaper`. |
| [cliphist-rofi.sh](../../raw_configs/hypr/scripts/cliphist-rofi.sh) | `[-c]` (opcional: limpiar historial) | `cliphist`, `rofi`, `wl-copy`, `notify-send` | Sin argumentos despliega el historial en Rofi y copia la entrada decodificada al portapapeles (`Super + V`). Con `-c` ejecuta `cliphist wipe` (`Super + Shift + V`). |
| [emoji-picker.sh](../../raw_configs/hypr/scripts/emoji-picker.sh) | Ninguno | `rofi`, `awk`, `wl-copy`, `notify-send` | Selector autónomo de emojis en Rofi (`Super + ,`). Copia el carácter seleccionado al portapapeles mediante `wl-copy` y emite notificación. |
| [glyph-picker.sh](../../raw_configs/hypr/scripts/glyph-picker.sh) | Ninguno | `rofi`, `awk`, `wl-copy`, `notify-send` | Selector autónomo de glifos Nerd Font en Rofi (`Super + .`). Copia el glifo seleccionado al portapapeles mediante `wl-copy`. |
| [keybinds_hint.sh](../../raw_configs/hypr/scripts/keybinds_hint.sh) | `[c]` (ignorado; invocado desde `keybindings.conf`) | `python3`, `rofi`, `hyprctl`, `jq`, `gsettings`, `notify-send` | Muestra en Rofi la guía interactiva de atajos (`Super + H`) desde la caché `/tmp/keybinds_hint.rofi` y regenera dicha caché al salir mediante `hint-hyprland.py --format rofi`. Al seleccionar una fila, ejecuta `hyprctl dispatch` con el despachador y argumento correspondientes. |
| [keyboardswitch.sh](../../raw_configs/hypr/scripts/keyboardswitch.sh) | Ninguno | `hyprctl`, `jq`, `notify-send` | Cambia la distribución de teclado (`hyprctl switchxkblayout all next`), consulta `active_keymap` del teclado principal en `hyprctl -j devices` y notifica el layout activo (`Super + K`). |
| [logoutlaunch.sh](../../raw_configs/hypr/scripts/logoutlaunch.sh) | `[1\|2]` (estilo de layout; por defecto `1`) | `wlogout`, `hyprctl`, `jq`, `envsubst`, `pgrep`, `pkill` | Lanza el menú de sesión (`Ctrl + Alt + Del`) en modo `layer-shell`. Lee resolución, escala y margen izquierdo reservado (`reserved[0]`) del monitor enfocado, sustituye variables de dimensiones en `~/.config/wlogout/style_<n>.css` y respeta el área reservada mediante `-L`. |
| [screenshot.sh](../../raw_configs/hypr/scripts/screenshot.sh) | `[modo] [accion] [delay]` (`modo`: `area`, `window`, `output`, `screen\|all`; `accion`: `edit`, `copy`, `save`; `delay`: segundos) | `grim`, `slurp`, `swappy`, `wl-copy`, `hyprctl`, `jq`, `notify-send` | Orquestador Wayland sin demonios residentes. En `edit` abre Swappy; en `copy` copia PNG al portapapeles; en `save` guarda en `${XDG_PICTURES_DIR:-$HOME/Imágenes}/Capturas/Captura_<fecha>.png` y copia simultáneamente al portapapeles. |
| [volumecontrol.sh](../../raw_configs/hypr/scripts/volumecontrol.sh) | `<-o\|-i> [-q] <i\|d\|m> [step]` (`step` por defecto `5`, env `VOLUME_STEPS`) | `wpctl`, `awk`, `grep`, `notify-send` | Controla salida (`-o`) o entrada (`-i`) de audio PipeWire mediante `wpctl` (`i` subir con tope `1.0`, `d` bajar, `m` alternar silencio, `-q` sin notificaciones). Permanece disponible como utilidad CLI aunque [keybindings.conf](../../raw_configs/hypr/keybindings.conf) delega las teclas de volumen a `swayosd-client`. |
| [keybinds/hint-hyprland.py](../../raw_configs/hypr/scripts/keybinds/hint-hyprland.py) | `--format {json,md,dmenu,rofi}`, `--show-unbind` | `python3`, `hyprctl` | Consulta en vivo `hyprctl binds -j`, interpreta encabezados jerárquicos `$d=[Grupo\|Subgrupo]`, resuelve `modmask`, `keycode` y `submaps`, y exporta el catálogo en formato JSON, Markdown, dmenu o Rofi. Con `--show-unbind` detecta combinaciones duplicadas. |



