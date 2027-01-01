# 03.1 — Sistema de Diseño y Escalado Declarativo

Este documento describe la arquitectura implementada en [modules/style.nix](../../modules/style.nix) y [modules/desktop.nix](../../modules/desktop.nix) para parametrizar la apariencia visual y adaptar la densidad de pantalla en Wayland sin recurrir al escalado fraccional.

---

## 1. Escalado Fraccional en Wayland frente a Escala Nativa 1.0

En compositores Wayland (como Hyprland sobre Aquamarine), configurar una escala fraccional inferior a `1.0` (por ejemplo, `scale = 0.8` en un panel `1366x768`) introduce tres problemas técnicos:

1. **Remuestreo de texto:** El compositor renderiza la superficie a una resolución virtual y aplica filtrado bilineal o bicúbico, degradando la nitidez del *subpixel rendering*.
2. **Cuantización forzada:** Ciertas fracciones se redondean a pasos discretos (como `2/3 = 0.67`), provocando saltos de tamaño entre componentes.
3. **Sobrecarga de GPU:** Exige reescalado continuo de los buffers de ventana en cada fotograma.

### Enfoque Adoptado: Escala Fija `1.0` + Parametrización Declarativa
Todos los monitores mantienen `scale = 1`. La densidad visual de cada equipo se controla mediante las 32 opciones tipadas declaradas en `options.mySystem` dentro de [modules/style.nix](../../modules/style.nix).

---

## 2. Especificación Completa de `options.mySystem`

Las 32 opciones declaradas en [modules/style.nix](../../modules/style.nix) constituyen el contrato de parametrización que cada perfil en `hosts/<host>/default.nix` puede heredar o sobreescribir:

| # | Opción (`mySystem.*`) | Tipo Nix | Valor por Defecto | Descripción Técnica |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `fontSize` | `lib.types.number` | `11` | Tamaño base de tipografía del sistema (GTK, Qt5CT/Qt6CT, Alacritty, DConf, XSettingsd, Rofi fullscreen). |
| 2 | `performanceProfile` | `lib.types.enum [ "low" "balanced" "full" ]` | `"full"` | Perfil de rendimiento visual de Hyprland (`low`, `balanced` o `full`). |
| 3 | `cursorSize` | `lib.types.int` | `24` | Tamaño del cursor del ratón (XCursor, Hyprcursor, GTK, DConf y XSettingsd). |
| 4 | `waybarFontSize` | `lib.types.str` | `"13px"` | Tamaño tipográfico inyectado en `waybar/style.css` (`@WAYBAR_FONT_SIZE@`). |
| 5 | `rofiFontSize` | `lib.types.str` | `"10"` | Tamaño tipográfico del lanzador Rofi en `rofi/config.rasi` (`@ROFI_FONT@`). |
| 6 | `rofiWidth` | `lib.types.str` | `"600px"` | Ancho de la ventana de Rofi en `rofi/config.rasi` (`@ROFI_WIDTH@`). |
| 7 | `rofiHeight` | `lib.types.str` | `"350px"` | Altura de la ventana de Rofi en `rofi/config.rasi` (`@ROFI_HEIGHT@`). |
| 8 | `browserScale` | `lib.types.str` | `"1"` | Factor `--force-device-scale-factor` para navegadores Chromium/Brave y aplicaciones Electron (`electron-flags.conf`). |
| 9 | `extraBrowserFlags` | `lib.types.listOf lib.types.str` | `[ ]` | Banderas adicionales específicas de hardware para navegadores Chromium/Brave. |
| 10 | `hyprHostEnv` | `lib.types.listOf lib.types.str` | `[ ]` | Variables de entorno específicas de hardware (formato `VAR,VALOR`) generadas en `hypr/host-env.conf`. |
| 11 | `cursorSensitivity` | `lib.types.str` | `"0.2"` | Sensibilidad del puntero en Hyprland (`-1.0` a `1.0`), inyectada en `hypr/userprefs.conf`. |
| 12 | `scrollFactor` | `lib.types.str` | `"0.75"` | Factor de desplazamiento vertical en Hyprland, inyectado en `hypr/userprefs.conf`. |
| 13 | `hyprActiveBorder` | `lib.types.str` | `"rgba(ffffffff)"` | Color o gradiente del borde de ventana activa en `hypr/userprefs.conf`. |
| 14 | `hyprBorderSize` | `lib.types.int` | `1` | Grosor en píxeles del borde de ventanas en `hypr/userprefs.conf`. |
| 15 | `hyprRounding` | `lib.types.int` | `14` | Radio de curvatura de esquinas de ventanas en `hypr/userprefs.conf`. |
| 16 | `swayncWidth` | `lib.types.int` | `380` | Ancho del Centro de Control de SwayNC en píxeles (`@SWAYNC_WIDTH@`). |
| 17 | `swayncHeight` | `lib.types.int` | `860` | Altura del Centro de Control de SwayNC en píxeles (`@SWAYNC_HEIGHT@`). |
| 18 | `swayncNotificationWidth` | `lib.types.int` | `350` | Ancho de la ventana emergente de notificación de SwayNC en píxeles (`@SWAYNC_NOTIFICATION_WIDTH@`). |
| 19 | `swayncIconSize` | `lib.types.int` | `64` | Tamaño en píxeles de iconos de notificación en SwayNC (`@SWAYNC_ICON_SIZE@`). |
| 20 | `swayncTitleSize` | `lib.types.str` | `"16px"` | Tamaño tipográfico del título del Centro de Control de SwayNC (`@SWAYNC_TITLE_SIZE@`). |
| 21 | `swayncSummarySize` | `lib.types.str` | `"14px"` | Tamaño tipográfico del resumen de notificación en SwayNC (`@SWAYNC_SUMMARY_SIZE@`). |
| 22 | `swayncBodySize` | `lib.types.str` | `"13px"` | Tamaño tipográfico del cuerpo de notificación en SwayNC (`@SWAYNC_BODY_SIZE@`). |
| 23 | `swayosdFontSize` | `lib.types.str` | `"13px"` | Tamaño tipográfico de SwayOSD inyectado en `swayosd/style.css` (`@SWAYOSD_FONT_SIZE@`). |
| 24 | `swayosdPadding` | `lib.types.str` | `"6px 14px"` | Padding de la píldora de SwayOSD inyectado en `swayosd/style.css` (`@SWAYOSD_PADDING@`). |
| 25 | `hyprshellFontSize` | `lib.types.str` | `"13px"` | Tamaño tipográfico de Hyprshell inyectado en `hyprshell/styles.css` (`@HYPRSHELL_FONT_SIZE@`). |
| 26 | `backlightDevice` | `lib.types.str` | `"intel_backlight"` | Dispositivo en `/sys/class/backlight/` inyectado en `swaync/config.json` (`@BACKLIGHT_DEVICE@`). |
| 27 | `rofiLauncherPadding` | `lib.types.str` | `"60px 120px 40px 120px"` | Padding simétrico base (`top right bottom left`) para el lanzador fullscreen `rofi/launcher.rasi`. |
| 28 | `rofiLauncherColumns` | `lib.types.int` | `6` | Número de columnas de la cuadrícula en `rofi/launcher.rasi`. |
| 29 | `rofiLauncherLines` | `lib.types.int` | `4` | Número de filas de la cuadrícula en `rofi/launcher.rasi`. |
| 30 | `rofiLauncherIconSize` | `lib.types.str` | `"64px"` | Tamaño de iconos de aplicaciones en `rofi/launcher.rasi`. |
| 31 | `rofiBooksPadding` | `lib.types.str` | `"40px 80px 30px 80px"` | Padding simétrico base (`top right bottom left`) para el selector fullscreen `rofi/books.rasi`. |
| 32 | `rofiBooksLines` | `lib.types.int` | `10` | Número de filas visibles en `rofi/books.rasi`. |
| 33 | `waybarConfig` | `lib.types.listOf lib.types.attrs` | 1 barra en `eDP-1` (`height = 26`, `spacing = 4`) | Estructura Nix de barras Waybar compilada a JSON en `~/.config/waybar/config.json`. |

### Perfiles de Rendimiento Escalonado (`performanceProfile`)
Cada host selecciona su perfil en `hosts/<host>/default.nix`, generando `~/.config/hypr/performance.conf` y controlando `~/.config/hypr/windowrules-opacity.conf` en [modules/desktop.nix](../../modules/desktop.nix):
* **`low` (Modo Matte Solid — `jorge-terciaria`, `example`):** Desactiva `blur`, `shadow` y `animations`; fija `active_opacity = 1.0` e `inactive_opacity = 1.0` en Hyprland y Alacritty (`opacity = 1.0`, `blur = false`), omite las reglas de `windowrules-opacity.conf`, eleva los fondos de Waybar (`rgba(28, 28, 30, 0.96)`) y Rofi (`rgba(15, 15, 18, 0.95)`) y define `col.inactive_border = rgba(3a3a3cff)`.
* **`balanced`:** Habilita animaciones, reglas de opacidad de [windowrules-opacity.conf](../../raw_configs/hypr/windowrules-opacity.conf) y `blur` de 1 pasada (`size = 6`, `passes = 1`) sin sombras.
* **`full` (Valor por defecto — `jorge-secundaria`):** Habilita `blur` de 2 pasadas (`size = 8`, `passes = 2`), sombras, reglas de opacidad y animaciones.

---

## 3. Propagación del Sistema de Diseño a Componentes Visuales

Los parámetros de `mySystem` se propagan de forma determinista a todas las capas gráficas del entorno:

| Componente | Archivos Generados en `~/.config/` | Origen / Plantilla | Parámetros / Tokens Inyectados |
| :--- | :--- | :--- | :--- |
| **GTK3 / GTK4 / DConf** | `gtk-3.0/*`, `gtk-4.0/*`, base DConf | [modules/style.nix](../../modules/style.nix) | Tema `WhiteSur-Dark`, iconos `Tela-circle-dark`, cursor `macOS` (`apple-cursor`, parametrizable vía `cursorTheme`/`cursorPackage` y `cursorSize`), fuente `JetBrainsMono Nerd Font` (`fontSize`), `gtk4.theme = null` y `color-scheme = "prefer-dark"`. |
| **X11 / XWayland (`xsettingsd`)** | `xsettingsd/xsettingsd.conf` | [modules/style.nix](../../modules/style.nix) | `Net/ThemeName`, `Net/IconThemeName`, `Gtk/CursorThemeName`, `Gtk/CursorThemeSize` (`cursorSize`), `Gtk/FontName` (`fontSize`), `Xft/Antialias`, `Xft/Hinting`, `Xft/HintStyle "hintfull"`, `Xft/RGBA "rgb"`. |
| **Qt5 / Qt6 (`qt5ct`, `qt6ct`)** | `qt5ct/qt5ct.conf`, `qt6ct/qt6ct.conf` | [raw_configs/qt5ct/qt5ct.conf](../../raw_configs/qt5ct/qt5ct.conf), [raw_configs/qt6ct/qt6ct.conf](../../raw_configs/qt6ct/qt6ct.conf) | Estilo `fusion` con plataforma `qtct`, iconos `Tela-circle-dark` y token `@FONT_SIZE@` reemplazado por `mySystem.fontSize`. |
| **Terminal Alacritty** | `alacritty/alacritty.toml` | [modules/apps.nix](../../modules/apps.nix) | `font.size = fontSize`, `window.padding` adaptativo (`10` si `fontSize < 10`, `14` en caso contrario) y opacidad `1.0` en perfil `low`. |
| **Waybar** | `waybar/config.json`, `waybar/modules.json`, `waybar/style.css`, `waybar/theme.css`, `waybar/config_vertical.json` | [raw_configs/waybar/](../../raw_configs/waybar/) | `waybarConfig` (JSON), `@WAYBAR_FONT_SIZE@` en `style.css`, `@WAYBAR_BAR_BG@` en `theme.css` (`0.96` en `low`, `0.65` en el resto), `modules.json` y perfil vertical `config_vertical.json`. |
| **Rofi** | `rofi/theme.rasi`, `rofi/config.rasi`, `rofi/launcher.rasi`, `rofi/books.rasi` | [raw_configs/rofi/](../../raw_configs/rofi/) | `@ROFI_MAIN_BG@` en `theme.rasi` (`0.95` en `low`, `0.78` en el resto); `@ROFI_FONT@`, `@ROFI_WIDTH@`, `@ROFI_HEIGHT@` en `config.rasi`; `@ROFI_FONT_SIZE@`, `@ROFI_LAUNCHER_*@` en `launcher.rasi`; `@ROFI_FONT_SIZE@`, `@ROFI_BOOKS_*@` en `books.rasi`. |
| **SwayNC** | `swaync/config.json`, `swaync/style.css` | [raw_configs/swaync/](../../raw_configs/swaync/) | `@SWAYNC_WIDTH@`, `@SWAYNC_HEIGHT@`, `@SWAYNC_NOTIFICATION_WIDTH@`, `@SWAYNC_ICON_SIZE@`, `@BACKLIGHT_DEVICE@` en `config.json`; `@SWAYNC_TITLE_SIZE@`, `@SWAYNC_SUMMARY_SIZE@`, `@SWAYNC_BODY_SIZE@` en `style.css`. |
| **SwayOSD** | `swayosd/style.css` | [raw_configs/swayosd/style.css](../../raw_configs/swayosd/style.css) | `@SWAYOSD_FONT_SIZE@` (`swayosdFontSize`) y `@SWAYOSD_PADDING@` (`swayosdPadding`). |
| **Hyprshell** | `hyprshell/config.toml`, `hyprshell/styles.css` | [raw_configs/hyprshell/](../../raw_configs/hyprshell/) | `config.toml` enlazado directamente y `@HYPRSHELL_FONT_SIZE@` (`hyprshellFontSize`) inyectado en `styles.css`. |
| **wlogout** | `wlogout/layout_1`, `wlogout/layout_2`, `wlogout/style_1.css`, `wlogout/style_2.css`, `wlogout/icons/` | [raw_configs/wlogout/](../../raw_configs/wlogout/) | Directorio completo enlazado declarativamente a `~/.config/wlogout` con dos variantes de disposición (`layout_1`/`layout_2`) y estilos asociados (`style_1.css`/`style_2.css`). |
| **Navegadores y Electron** | `brave-flags.conf`, `chromium-flags.conf`, `electron-flags.conf` | [modules/apps.nix](../../modules/apps.nix), [modules/scripts.nix](../../modules/scripts.nix) | `--force-device-scale-factor=<browserScale>` (cuando `browserScale != "1"`) en Brave/Chromium y Electron, más `extraBrowserFlags` en navegadores. |
| **Fontconfig** | `fontconfig/fonts.conf` | [modules/style.nix](../../modules/style.nix) | Declara `<dir>~/.nix-profile/share/fonts</dir>` y aliases Nerd Font (`JetBrainsMono NF`, `JetBrainsMono NFM`, `monospace`, fallback `sans-serif`/`serif`). |

### Compatibilidad de Temas e Iconos en Debian
[modules/style.nix](../../modules/style.nix) enlaza los paquetes del Nix Store tanto en `~/.local/share/{themes,icons}/` como en `~/.themes/` y `~/.icons/` (`WhiteSur-Dark`, `Tela-circle-dark`, `${cursorTheme}` — por defecto `macOS` desde `pkgs.apple-cursor`) y genera `~/.local/share/icons/default/index.theme` heredando `${cursorTheme}`, manteniendo consistencia en aplicaciones Flatpak y binarios externos al entorno Nix.

---

## 4. Arquitectura Modular de la Barra de Estado (Waybar)

Para evitar duplicación entre hosts y monitores, Waybar sigue un patrón declarativo centralizado:

### 1. Fuente Única de Módulos: `modules.json`
* **Ubicación:** [raw_configs/waybar/modules.json](../../raw_configs/waybar/modules.json) (enlazado a `~/.config/waybar/modules.json`).
* **Widgets incluidos:**
  * `hyprland/workspaces` y `hyprland/window`
  * `clock` y `clock#compact` (intervalo de 30s sin segundos, formato localizado `{:L%a %d %b  %H:%M}` en `es_EC.UTF-8` respaldado por `LOCALE_ARCHIVE` con `pkgs.glibcLocalesUtf8`, y calendario integrado en tooltip)
  * `network` y `bluetooth` (clic a `nm-connection-editor` y `blueman-manager`, evitando los applets residentes `nm-applet` y `blueman-applet`)
  * `pulseaudio` (control de volumen sobre PipeWire)
  * `battery` (integración con UPower D-Bus, tooltip de consumo en Watts `{power}W` y clic al Centro de Control)
  * `custom/notification` (SwayNC con estado DND e inhibición de alertas)
  * `custom/launcher` (menú Rofi) y `custom/session` (menú de sesión wlogout)
  * Los módulos `cpu` y `memory` se omiten de las barras para evitar polling periódico; el monitoreo del sistema se abre bajo demanda con `Ctrl + Shift + Esc` (`btop`).

### 2. Generación Tipada (`mySystem.waybarConfig`) y Estilos (`theme.css` / `style.css`)
La configuración de barras se define en Nix dentro de `mySystem.waybarConfig` y se serializa a JSON en [modules/desktop.nix](../../modules/desktop.nix):

```nix
xdg.configFile."waybar/config.json".text = builtins.toJSON config.mySystem.waybarConfig;
```

* **Panel Único ([hosts/jorge-terciaria/default.nix](../../hosts/jorge-terciaria/default.nix), [hosts/example/default.nix](../../hosts/example/default.nix)):** Hereda la barra horizontal por defecto de `26px` en `eDP-1`.
* **Dual Monitor ([hosts/jorge-secundaria/default.nix](../../hosts/jorge-secundaria/default.nix)):** Declara dos barras de `24px` (`HDMI-A-1`/`DP-1` con `hyprland/window` y `mpris`, y `eDP-1` en formato reducido); el margen de 228px en `eDP-1` lo aplica Hyprland mediante `addreserved`.
* **Rotación Vertical ([raw_configs/waybar/config_vertical.json](../../raw_configs/waybar/config_vertical.json)):** Perfil de `28px` cargado automáticamente por [start_waybar.sh](../../raw_configs/hypr/start_waybar.sh) cuando [hypr-rotate](../../raw_configs/scripts/hypr-rotate) rota la pantalla a 90° o 270°.
* **Separación de Tema y Layout:** [raw_configs/waybar/theme.css](../../raw_configs/waybar/theme.css) recibe el fondo opaco o translúcido (`@WAYBAR_BAR_BG@`) según `performanceProfile`, mientras [raw_configs/waybar/style.css](../../raw_configs/waybar/style.css) recibe `@WAYBAR_FONT_SIZE@`.

### 3. Integración con el Centro de Control (SwayNC)
El clic sobre los módulos de batería o notificaciones abre el Centro de Control [swaync](../../raw_configs/swaync), centralizando controles de energía, volumen, brillo y notificaciones.
