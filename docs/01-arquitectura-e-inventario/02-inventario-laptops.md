# 01.2 — Inventario de Laptops y Gestión de Hardware

Este documento especifica los perfiles de hardware declarados en `hosts/`, sus diferencias físicas, la configuración de monitores y las capacidades opcionales de Nivel 1 (Debian) para cada equipo y para el perfil plantilla de referencia.

---

## 1. Tabla Comparativa de Parámetros `mySystem`

Los valores marcados con `(default)` se heredan automáticamente de [modules/style.nix](../../modules/style.nix) al no sobreescribirse en `hosts/<host>/default.nix`.

| Parámetro (`mySystem`) | `jorge-terciaria` | `jorge-secundaria` | `example` (Plantilla) | Propósito Técnico |
| :--- | :--- | :--- | :--- | :--- |
| **Rol del Perfil** | Lectura, estudio y multimedia (bajo consumo) | Estación fija / desarrollo con monitor externo | Plantilla de referencia validada en CI | Propósito de despliegue. |
| **Resolución Nativa (`eDP-1`)** | 1920x1080 (1080p) | 1366x768 (768p) | Genérica (`preferred`) | Panel interno del equipo. |
| **`performanceProfile`** | `"low"` | `"full"` | `"low"` | Perfil visual de Hyprland (`low`: modo Matte Solid sin blur/sombras/animaciones; `full`: blur 2 pasadas, sombras y animaciones). |
| **`fontSize`** | `11` | `9` | `11` | Tamaño de fuente base (GTK, Qt5CT/Qt6CT, Alacritty, DConf, XSettingsd). |
| **`cursorSize`** | `24` | `20` | `24` | Tamaño de puntero (`macOS` vía `apple-cursor`) en Wayland y XWayland. |
| **`waybarFontSize`** | `"13px"` | `"11px"` | `"13px"` | Tamaño tipográfico de la barra de estado Waybar. |
| **`rofiFontSize`** | `"10"` | `"8.5"` | `"10"` | Tamaño tipográfico del lanzador Rofi (`config.rasi`). |
| **`rofiWidth` x `rofiHeight`** | `"600px"` x `"350px"` | `"440px"` x `"270px"` | `"600px"` x `"350px"` | Dimensiones de ventana de Rofi según densidad del panel. |
| **`browserScale`** | `"1"` | `"0.8"` | `"1"` | Factor `--force-device-scale-factor` para Brave/Chromium y aplicaciones Electron (`electron-flags.conf`). |
| **`extraBrowserFlags`** | `["--render-node-override=/dev/dri/by-path/pci-0000:00:02.0-render"]` | `[ ]` (default) | `[ ]` (default) | Flags específicos de hardware para Brave/Chromium. |
| **`hyprHostEnv`** | `LIBVA_DRIVER_NAME=iHD`, `DRI_PRIME=0`, `VK_DRIVER_FILES`, `MESA_VK_DEVICE_SELECT=8086:5917!` | `[ ]` (default) | `[ ]` (default) | Variables `env = VAR,VALOR` cargadas en `host-env.conf` al iniciar Hyprland. |
| **`cursorSensitivity`** | `"0.35"` | `"0.2"` (default) | `"0.2"` (default) | Aceleración del puntero en Hyprland (`-1.0` a `1.0`). |
| **`scrollFactor`** | `"0.27"` | `"0.75"` (default) | `"0.75"` (default) | Factor de desplazamiento vertical del touchpad. |
| **`hyprBorderSize`** | `2` | `1` (default) | `2` | Grosor en píxeles del borde de ventanas en Hyprland. |
| **`hyprRounding`** | `14` (default) | `10` | `14` (default) | Radio de curvatura de esquinas de ventanas en Hyprland. |
| **`hyprActiveBorder`** | `"rgba(ffffffc6)"` | `"rgba(ffffffc6)"` | `"rgba(ffffffc6)"` | Color del borde de ventana activa en Hyprland. |
| **`swayncWidth` x `swayncHeight`** | `380` x `860` (default) | `300` x `620` | `380` x `860` (default) | Dimensiones del Centro de Control de SwayNC en píxeles. |
| **`swayncNotificationWidth`** | `350` (default) | `280` | `350` (default) | Ancho de la ventana emergente de notificación de SwayNC. |
| **`swayncIconSize`** | `64` (default) | `48` | `64` (default) | Tamaño de iconos de notificación en SwayNC. |
| **`swayncTitleSize` / `SummarySize` / `BodySize`** | `"16px"` / `"14px"` / `"13px"` (default) | `"13px"` / `"12px"` / `"11px"` | `"16px"` / `"14px"` / `"13px"` (default) | Escala tipográfica del panel y alertas de SwayNC. |
| **`swayosdFontSize` / `swayosdPadding`** | `"13px"` / `"6px 14px"` (default) | `"11px"` / `"5px 10px"` | `"13px"` / `"6px 14px"` (default) | Tipografía y padding de la píldora de SwayOSD. |
| **`hyprshellFontSize`** | `"13px"` (default) | `"11px"` | `"13px"` (default) | Tamaño tipográfico del selector de ventanas Hyprshell. |
| **`backlightDevice`** | `"intel_backlight"` (default) | `"amdgpu_bl0"` | `"intel_backlight"` (default) | Dispositivo en `/sys/class/backlight/` usado por el widget de brillo de SwayNC. |
| **`rofiLauncherPadding`** | `"60px 120px 40px 120px"` (default) | `"40px 80px 30px 80px"` | `"60px 120px 40px 120px"` (default) | Padding simétrico base del lanzador fullscreen (`launcher.rasi`); `rofi-launcher` suma `reserved[0]` dinámicamente por monitor. |
| **`rofiLauncherColumns` x `Lines`** | `6` x `4` (default) | `5` x `3` | `6` x `4` (default) | Cuadrícula de aplicaciones en `launcher.rasi`. |
| **`rofiLauncherIconSize`** | `"64px"` (default) | `"48px"` | `"64px"` (default) | Tamaño de iconos de aplicaciones en `launcher.rasi`. |
| **`rofiBooksPadding`** | `"40px 80px 30px 80px"` (default) | `"30px 60px 20px 60px"` | `"40px 80px 30px 80px"` (default) | Padding simétrico base del selector fullscreen `books.rasi`; `selector-libros.sh` suma `reserved[0]` dinámicamente por monitor. |
| **`rofiBooksLines`** | `10` (default) | `7` | `10` (default) | Filas visibles en el selector `books.rasi`. |
| **`waybarConfig`** | 1 barra `eDP-1` (`26px`, default) | 2 barras (`HDMI-A-1`/`DP-1` completa + `eDP-1` compacta, `24px`) | 1 barra `eDP-1` (`26px`, default) | Definición declarativa de barras compilada a `waybar/config.json`. |

---

## 2. Comparativa de `monitors.conf`

| Perfil | Archivo | Reglas de Monitores | Workspaces Fijados |
| :--- | :--- | :--- | :--- |
| **`jorge-terciaria`** | [hosts/jorge-terciaria/monitors.conf](../../hosts/jorge-terciaria/monitors.conf) | `eDP-1, preferred, auto, 1` y fallback `, preferred, auto, 1` | Sin fijación estática (panel único). |
| **`jorge-secundaria`** | [hosts/jorge-secundaria/monitors.conf](../../hosts/jorge-secundaria/monitors.conf) | `HDMI-A-1` y `DP-1` en `1366x768@60, 0x0, 1`; `eDP-1` en `1366x768@60, 1366x0, 1`; `eDP-1, addreserved, 0, 0, 228, 0`; fallback `, preferred, auto, 1` | `eDP-1`: `1` (default), `2`, `5`, `6`, `9`, `10`. `HDMI-A-1`: `3` (default), `4`, `7`, `8`. |
| **`example`** | [hosts/example/monitors.conf](../../hosts/example/monitors.conf) | Fallback único `, preferred, auto, 1` | Sin fijación estática. |

---

## 3. Matriz de Capacidades de Nivel 1 (`hosts/*/system.conf`)

Cada host declara en `system.conf` qué módulos opcionales de `setup/modules/` instala [setup/instalar.sh](../../setup/instalar.sh) (`1` = habilitado, `0` = deshabilitado):

| Flag (`system.conf`) | Módulo en `setup/modules/` | `jorge-terciaria` | `jorge-secundaria` | `example` |
| :--- | :--- | :---: | :---: | :---: |
| `ENABLE_STEAM` | `steam` | `1` | `1` | `0` |
| `ENABLE_WINE` | `wine` | `1` | `1` | `0` |
| `ENABLE_KVM` | `kvm` | `1` | `0` | `0` |
| `ENABLE_DOCKER` | `docker` | `1` | `1` | `0` |
| `ENABLE_DOTNET` | `dotnet` | `1` | `1` | `0` |
| `ENABLE_PSEINT` | `pseint` | `1` | `1` | `0` |
| `ENABLE_ANTIGRAVITY` | `antigravity` | `1` | `1` | `0` |
| `ENABLE_NETSEC` | `netsec` | `1` | `0` | `0` |
| `ENABLE_VPN` | `vpn` | `1` | `0` | `0` |

Referencias de manifiestos: [hosts/jorge-terciaria/system.conf](../../hosts/jorge-terciaria/system.conf), [hosts/jorge-secundaria/system.conf](../../hosts/jorge-secundaria/system.conf) y [hosts/example/system.conf](../../hosts/example/system.conf).

---

## 4. Perfil 1: `jorge-terciaria` (Laptop Terciaria — Lectura, Estudio y Multimedia)

* **Ruta de Configuración:** [hosts/jorge-terciaria/](../../hosts/jorge-terciaria/)
* **Hardware:** Dell Inspiron 5570 (Intel Core i7-8550U, Intel UHD 620 con VA-API H.264/VP9/HEVC + AMD Radeon R7 M360 dedicada, SSD `sda` + HDD `sdb`).
* **Perfil Térmico, Gráfico y de Autonomía:**
  * `performanceProfile = "low"` en Hyprland (modo **Matte Solid**): desactiva blur, sombras y animaciones; aplica opacidad `1.0` en Alacritty y en todas las ventanas (omitiendo `windowrules-opacity.conf`), fondos de Waybar (`0.96`) y Rofi (`0.95`), y bordes diferenciados (`col.inactive_border = rgba(3a3a3cff)`, `hyprActiveBorder = "rgba(ffffffc6)"`, `hyprBorderSize = 2`).
  * **Aislamiento en iGPU Intel UHD 620 (`0000:00:02.0` / `8086:5917`):** Declarado en [default.nix](../../hosts/jorge-terciaria/default.nix) mediante `LIBVA_DRIVER_NAME=iHD`, `DRI_PRIME=0`, `VK_DRIVER_FILES=/usr/share/vulkan/icd.d/intel_icd.json`, `MESA_VK_DEVICE_SELECT=8086:5917!` y `--render-node-override=/dev/dri/by-path/pci-0000:00:02.0-render` en Brave. Impide que Chromium o el loader de Vulkan enumeren `radeon_icd.json` y despierten la dGPU AMD Radeon R7 M360 desde `D3cold`. Se omite `AQ_DRM_DEVICES` porque Aquamarine utiliza `:` como delimitador de lista (invalida rutas `by-path` con dirección PCI) y la dGPU AMD carece de salidas KMS, por lo que Aquamarine la omite por diseño.
  * Drop-in TLP específico ([setup/etc/tlp.d/99-jorge-terciaria.conf](../../setup/etc/tlp.d/99-jorge-terciaria.conf) sobre [10-base.conf](../../setup/etc/tlp.d/10-base.conf)): sin Turbo Boost en AC/BAT, EPP `balance_power`, `CPU_MAX_PERF` limitado a 70% (AC) / 55% (BAT), Intel UHD 620 limitada a 850 MHz (AC) / 600 MHz (BAT), `RUNTIME_PM_ON_AC=auto` excluyendo `ath10k_pci`, `PCIE_ASPM=default` y `WIFI_PWR=off` para estabilidad del Wi-Fi QCA9377, y discos declarados por ID persistente (`tlp diskid`) sin *spin-down* agresivo sobre el HDD que aloja `/home` (`APM=192` en batería).
  * **Virtualización Bajo Demanda (`ENABLE_KVM=1`):** Stack `qemu-kvm`, `libvirt`, `virt-manager` y `ovmf` (UEFI) en modo **socket activation** (`libvirtd.socket` y `virtlogd.socket` habilitados; `libvirtd.service` y `virtlogd.service` deshabilitados en reposo) con pool de almacenamiento `default` en `/home/vms` e ISOs en `/home/vms/iso` para reservar la partición raíz `/` en SSD.
* **Calibración de Touchpad:**
  Definida en [default.nix](../../hosts/jorge-terciaria/default.nix) para compensar la tasa de sondeo del panel táctil:
  * `cursorSensitivity = "0.35"`: incremento de respuesta (+0.10 sobre el valor anterior) en desplazamientos cortos.
  * `scrollFactor = "0.27"`: reducción de velocidad de desplazamiento vertical en lectura de documentos y navegación web.
* **Waybar:** Hereda la barra horizontal por defecto definida en `mySystem.waybarConfig` (`26px` de altura en `eDP-1`).

---

## 5. Perfil 2: `jorge-secundaria` (Dual Display + Compensación de Panel Dañado)

* **Ruta de Configuración:** [hosts/jorge-secundaria/](../../hosts/jorge-secundaria/)
* **Esquema de Pantallas:**
  * **Monitor Externo (`HDMI-A-1` / `DP-1`):** `1366x768@60Hz` posicionado en `0x0` (izquierda).
  * **Panel de Laptop (`eDP-1`):** `1366x768@60Hz` posicionado en `1366x0` (derecha).
* **Adaptación a 768p:** Sobreescribe las dimensiones de SwayNC (`300x620`, notificaciones `280px`), SwayOSD (`11px`, `5px 10px`), Hyprshell (`11px`), Rofi (`440x270`, cuadrícula `5x3`, `books` de `7` filas) y redondeo de ventanas (`hyprRounding = 10`) para evitar desbordamientos en 1366x768.

### Compensación de Franja Dañada en `eDP-1`
El panel interno presenta una franja vertical dañada en el borde izquierdo. Para restringir el área utilizable sin que ventanas o barras queden cubiertas por la zona dañada, [monitors.conf](../../hosts/jorge-secundaria/monitors.conf) aplica la directiva `addreserved`:

```ini
# Margen reservado: 228px en el margen izquierdo de eDP-1
monitor = eDP-1, addreserved, 0, 0, 228, 0
```

El compositor desplaza el origen útil del espacio de trabajo 228 píxeles a la derecha en `eDP-1`. Los lanzadores fullscreen de Rofi (`rofi-launcher` y `selector-libros.sh`) consultan dinámicamente `reserved[0]` del monitor enfocado vía `hyprctl monitors -j` y aplican `window { padding: 0px 0px 0px <reserved_left>px; }` sobre los paddings base simétricos (`40px 80px 30px 80px` y `30px 60px 20px 60px`), manteniendo centrado Rofi tanto en `eDP-1` (+228px) como en `HDMI-A-1` (+0px).

### Workspaces Intercalados en Bloques de 2
Declarados en [monitors.conf](../../hosts/jorge-secundaria/monitors.conf):
* **Panel de la Laptop (`eDP-1` — Derecha / Principal):** Workspaces `1` (`default:true`), `2`, `5`, `6`, `9`, `10`.
* **Monitor Externo (`HDMI-A-1` — Izquierda / Secundario):** Workspaces `3` (`default:true`), `4`, `7`, `8`.

---

## 6. Perfil Plantilla: `example`

* **Ruta de Configuración:** [hosts/example/](../../hosts/example/)
* **Propósito:** Plantilla base para incorporar nuevos equipos copiando el directorio como `hosts/<hostname>/` y ajustando los parámetros de [default.nix](../../hosts/example/default.nix), [monitors.conf](../../hosts/example/monitors.conf) y [system.conf](../../hosts/example/system.conf).
* **Validación Continua:** El flujo de CI ([.github/workflows/ci.yml](../../.github/workflows/ci.yml)) evalúa este perfil tanto en `nix flake check .` (como `${userConfig.username}@example`) como en el dry-run de Nivel 1 (`bash ./setup/instalar.sh --host example --dry-run`).

---

## 7. Diagnóstico de Monitores y Puertos de Video

Para inspeccionar conectores, resoluciones y escalas activas en Wayland:

```bash
# Listar monitores detectados por Wayland con detalles de resolución, escala y posición
hyprctl monitors

# Salida en formato JSON para inspección con jq
hyprctl monitors -j | jq '.[] | {name: .name, width: .width, height: .height, scale: .scale}'
```
