# 03.3 — Catálogo de Referencia de Atajos de Teclado (Hyprland)

Este catálogo resume todos los atajos de teclado configurados en [raw_configs/hypr/keybindings.conf](../../raw_configs/hypr/keybindings.conf) y el selector de ventanas gestionado por Hyprshell en [raw_configs/hyprshell/config.toml](../../raw_configs/hyprshell/config.toml).

> **Nota sobre `Super` (`$mainMod`):** La tecla `Super` corresponde tanto a la tecla Windows / Meta izquierda como a **`Right Ctrl`**, remapeado a `Super_R` mediante `kbOptions = "ctrl:swap_rwin_rctl"` en [user.nix](../../user.nix) (inyectado en [raw_configs/hypr/userprefs.conf](../../raw_configs/hypr/userprefs.conf) por [modules/desktop.nix](../../modules/desktop.nix)). Esto permite accionar todos los atajos `$mainMod` con ambas manos sin afectar `Ctrl` izquierdo ni `AltGr`.

---

## 1. Aplicaciones Principales y Lanzadores

| Atajo | Acción / Aplicación |
| :--- | :--- |
| `Super + Return` | Terminal Alacritty |
| `Super + A` | Antigravity IDE (`antigravity-ide`) |
| `Super + B` | Navegador web Brave |
| `Super + E` | Explorador de archivos terminal Yazi |
| `Super + Shift + E` | Explorador de archivos gráfico PCManFM-Qt (`F3` doble panel, `F4` terminal Alacritty) |
| `Super + M` | Zoom con patrón *Raise or Launch* (`zoom`) |
| `Super + O` | Bóveda de notas Obsidian (`obsidian`) |
| `Super + T` | Entorno de desarrollo Orca IDE (`orca-ide`) |
| `Super + P` | Entorno de pseudocódigo PSeInt (`wxpseint`) |
| `Ctrl + Shift + Esc` | Monitor del sistema interactivo (Btop) |
| `Super + Space` | Lanzador de aplicaciones (Rofi Drun) |
| `Super + Tab` | Selector de ventanas abiertas (Rofi Window) |
| `Alt + Tab` | Selector visual de ventanas gestionado por **Hyprshell** ([raw_configs/hyprshell/config.toml](../../raw_configs/hyprshell/config.toml), `windows.switch`) |
| `Super + V` | Historial del portapapeles (Cliphist + Rofi) |
| `Super + Shift + V` | Limpiar historial del portapapeles |
| `Super + ,` | Selector interactivo de emojis con Rofi |
| `Super + .` | Selector interactivo de glifos y símbolos con Rofi |
| `Super + H` | Guía de atajos en pantalla |

---

## 2. Gestión y Navegación de Ventanas

| Atajo | Acción |
| :--- | :--- |
| `Super + Q` | Cerrar ventana activa |
| `Super + Shift + Space` | Alternar ventana flotante / tiled |
| `Super + F` | Alternar pantalla completa (*Fullscreen*) |
| `Super + Shift + F` | Fijar ventana activa en todos los espacios (*Pin*) |
| `Super + G` | Alternar agrupación de ventanas (*Togglegroup*) |
| `Super + Ctrl + H` | Navegar al grupo activo anterior (`changegroupactive b`) |
| `Super + Ctrl + L` | Navegar al grupo activo siguiente (`changegroupactive f`) |
| `Super + J` | Alternar división de mosaico (*Togglesplit*) |
| `Super + Flechas` | Cambiar foco entre ventanas (Izquierda, Derecha, Arriba, Abajo) |
| `Super + Shift + Flechas` | Redimensionar ventana activa |
| `Super + Ctrl + Shift + Flechas` | Mover ventana dentro del espacio de trabajo |
| `Super + Botón Izquierdo Ratón` | Arrastrar / mover ventana flotante |
| `Super + Botón Derecho Ratón` | Redimensionar ventana con el ratón |

---

## 3. Disposición Rápida en Mosaico (*Window Mosaic*)

| Atajo | Posición / Cuadrante |
| :--- | :--- |
| `Super + Alt + 1` | Mitad izquierda |
| `Super + Alt + 2` | Mitad derecha |
| `Super + Alt + 3` | Mitad superior |
| `Super + Alt + 4` | Mitad inferior |
| `Super + Alt + 5` | Esquina inferior derecha |
| `Super + Alt + 0` | Centrado en pantalla |
| `Super + Alt + T` | Alternar modo mosaico |
| `Super + Alt + Flechas` | Desplazar ventana flotante en saltos de 80px |

---

## 4. Productividad, Estudio y Hardware Personalizado

| Atajo | Acción / Herramienta |
| :--- | :--- |
| `Super + L` | **Buscador de libros de estudio** (Rofi + Sioyek) |
| `Alt + R` | **Rotar pantalla de la laptop** (0° / 90° / 270°) |
| `Super + Shift + N` | Activar / Desactivar filtro de luz azul (Wlsunset) |
| `Super + Shift + B` | Ocultar / Mostrar barra superior Waybar |
| `Super + N` | Abrir / Cerrar centro de notificaciones (SwayNC) |
| `Super + K` | Alternar distribución de teclado (`keyboardswitch.sh`) |
| `Super + Ctrl + Alt + G` | Forzar **Modo Rendimiento GPU AMD** |
| `Super + Ctrl + Alt + P` | Forzar **Modo Bajo Consumo GPU AMD** |

---

## 5. Capturas de Pantalla (Grim + Slurp + Swappy)

| Atajo | Modo de Captura | Destino |
| :--- | :--- | :--- |
| `Print` | Selección de área | Abre editor y anotador interactivo **Swappy** |
| `Super + Shift + S` | Selección de área | Copia directa al portapapeles (sin GUI) |
| `Ctrl + Print` | Selección de área | Guarda archivo PNG en disco y copia al portapapeles |
| `Super + Print` | Ventana activa | Copia directa al portapapeles |
| `Super + Shift + Print` | Pantalla completa | Guarda archivo PNG en disco y copia al portapapeles |
| `Super + Shift + P` | Selector de color en pantalla | Copia código HEX al portapapeles |

---

## 6. Control de Hardware y Multimedia (SwayOSD)

| Tecla / Atajo | Función |
| :--- | :--- |
| `XF86AudioMute` | Silenciar / Activar altavoces con OSD |
| `XF86AudioMicMute` | Silenciar / Activar micrófono con OSD |
| `XF86AudioRaiseVolume` | Subir volumen con OSD |
| `XF86AudioLowerVolume` | Bajar volumen con OSD |
| `XF86MonBrightnessUp` | Subir brillo de pantalla con OSD |
| `XF86MonBrightnessDown` | Bajar brillo de pantalla con OSD |
| `XF86AudioPlay` / `Pause` | Reproducir / Pausar medios (Playerctl) |
| `XF86AudioNext` / `Prev` | Siguiente / Anterior pista |
| `Caps_Lock` | Indicador OSD de bloqueo de mayúsculas (`swayosd-client --caps-lock`) |
| `Num_Lock` | Indicador OSD de bloqueo numérico (`swayosd-client --num-lock`) |
| `Scroll_Lock` | Indicador OSD de bloqueo de desplazamiento (`swayosd-client --scroll-lock`) |

---

## 7. Espacios de Trabajo (*Workspaces*) y Sesión

| Atajo | Acción |
| :--- | :--- |
| `Super + [1..9, 0]` | Ir al espacio de trabajo correspondiente (1 al 10) |
| `Super + Shift + [1..9, 0]` | Mover ventana activa al espacio seleccionado |
| `Super + Ctrl + [1..9, 0]` | Mover ventana al espacio en silencio (*Silent*) |
| `Super + Ctrl + Flecha Der / Izq` | Ir al espacio siguiente / anterior (`workspace r+1` / `r-1`) |
| `Super + Ctrl + Alt + Flecha Der / Izq` | Mover ventana activa al espacio siguiente / anterior (`movetoworkspace r+1` / `r-1`) |
| `Super + Rueda Ratón (Abajo / Arriba)` | Recorrer espacios de trabajo existentes (`workspace e+1` / `e-1`) |
| `Super + Ctrl + Flecha Abajo` | Ir al espacio vacío más cercano (`workspace empty`) |
| `Super + Minus (-)` | Alternar espacio de trabajo especial (*Scratchpad*) |
| `Super + Shift + Minus (-)` | Mover ventana activa al scratchpad (`movetoworkspace special`) |
| `Super + Alt + Minus (-)` | Mover ventana activa al scratchpad en silencio (`movetoworkspacesilent special`) |
| `Super + Shift + L` | Bloquear pantalla (**Hyprlock**) |
| `Ctrl + Alt + Del` | Menú interactivo de apagado / reinicio (**Wlogout**) |
| `Super + Delete` | Salir de la sesión gráfica de Hyprland |

---

## 8. Atajos de Aplicaciones Especializadas

Para la referencia de atajos internos de herramientas de desarrollo, terminal y lectura técnica, consultar los documentos dedicados:

* **Neovim:** [04.1 Entorno Neovim](../04-desarrollo-shell-y-cli/01-entorno-neovim.md)
* **Sioyek y Tmux:** [04.2 Entorno Shell, CLI y DevSecOps](../04-desarrollo-shell-y-cli/02-entorno-shell-cli-y-devsecops.md)
