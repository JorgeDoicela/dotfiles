# 00 — Catálogo Maestro de Documentación Técnica (Docs-as-Code)

Este documento constituye el índice general y catálogo maestro de la biblioteca documental de **Desktop Infrastructure as Code (Desktop IaC)** para la gestión declarativa de estaciones de trabajo Debian + Hyprland mediante Nix Flakes y Home Manager.

La biblioteca sigue el estándar **Docs-as-Code** con **taxonomía jerárquica numérica modular** (5 carpetas temáticas `01-` a `05-` y 14 documentos especializados), rutas relativas dinámicas y diagramas técnicos Mermaid.

---

## 1. Estructura Jerárquica de la Biblioteca

```text
docs/
├── 00-indice-general.md
├── 01-arquitectura-e-inventario/
│   ├── 01-arquitectura-sistema.md
│   ├── 02-inventario-laptops.md
│   └── 03-inventario-archivos-repositorio.md
├── 02-sistema-base-y-hardware/
│   ├── 01-provisionamiento-base.md
│   ├── 02-gestion-gpu-amdgpu.md
│   └── 03-gestion-energetica-y-estabilidad.md
├── 03-escritorio-wayland-y-diseno/
│   ├── 01-diseno-y-escalado.md
│   ├── 02-compositor-hyprland-y-sesion.md
│   └── 03-referencia-atajos.md
├── 04-desarrollo-shell-y-cli/
│   ├── 01-entorno-neovim.md
│   └── 02-entorno-shell-cli-y-devsecops.md
└── 05-operaciones-y-automatizacion/
    ├── 01-ecosistema-scripts.md
    ├── 02-runbooks-operaciones.md
    └── 03-pipeline-documental-academico.md
```

---

## 2. Catálogo Completo por Dominio

### 01. Arquitectura e Inventario (`01-arquitectura-e-inventario/`)

| Código | Documento | Alcance Técnico |
| :---: | :--- | :--- |
| `01.1` | [Arquitectura del Sistema](01-arquitectura-e-inventario/01-arquitectura-sistema.md) | Modelo híbrido en 3 capas (Debian Nivel 1 + Nix Flakes Home Manager Standalone Nivel 2 + Flatpak Nivel 3), identidad en `user.nix`, `flake.lock`, auto-descubrimiento de hosts, CI (`.github/workflows/ci.yml`), aislamiento FUSE/VFS y resolución MIME. |
| `01.2` | [Inventario de Laptops](01-arquitectura-e-inventario/02-inventario-laptops.md) | Perfiles técnicos por host (`jorge-terciaria`, `jorge-secundaria` y plantilla `example`), tabla comparativa completa de `mySystem`, configuración de `monitors.conf`, compensación `addreserved` de 228 px y matriz de los 8 flags Nivel 1 (`system.conf`). |
| `01.3` | [Inventario de Archivos del Repositorio](01-arquitectura-e-inventario/03-inventario-archivos-repositorio.md) | Catálogo exhaustivo archivo por archivo y carpeta por carpeta de los 259 archivos del repositorio (raíz, `.github/`, `hosts/`, `modules/`, `setup/`, `raw_configs/`, `docs/`) con responsabilidad técnica y destino desplegado. |

### 02. Sistema Base y Hardware (`02-sistema-base-y-hardware/`)

| Código | Documento | Alcance Técnico |
| :---: | :--- | :--- |
| `02.1` | [Aprovisionamiento Base](02-sistema-base-y-hardware/01-provisionamiento-base.md) | Orquestador idempotente `setup/instalar.sh` (Núcleo Base Universal y 9 módulos opcionales en `setup/modules/*.sh`: `steam`, `wine`, `kvm`, `docker`, `dotnet`, `pseint`, `antigravity`, `netsec`, `vpn`), `setup/aplicar-grub-sddm.sh`, keyrings GPG, SSH + `ufw limit`, GRUB drop-in y SDDM. |
| `02.2` | [Gestión de GPU AMD e Híbrida](02-sistema-base-y-hardware/02-gestion-gpu-amdgpu.md) | Control dinámico DPM en `sysfs` (`low` vs `auto`), reglas udev, servicio `amdgpu-powersave`, mapeo `/usr/local/sbin/amdgpu-*` y `~/.local/bin/gpu-*`, y estrategia híbrida Intel UHD 620 + AMD Radeon R7 M360 (`D3cold`) en `jorge-terciaria`. |
| `02.3` | [Gestión Energética y Estabilidad](02-sistema-base-y-hardware/03-gestion-energetica-y-estabilidad.md) | Arquitectura TLP drop-in (`tlp.conf`, `10-base.conf`, `99-jorge-terciaria.conf`), `sysctl`, swap defensiva `/home/swapfile`, `earlyoom`, arranque silencioso (`system.conf`, `fsck-silent.conf`), socket activation (`docker`, `libvirtd`, `cups`), timers enmascarados y `dpkg-divert` de GVFS. |

### 03. Escritorio Wayland y Diseño (`03-escritorio-wayland-y-diseno/`)

| Código | Documento | Alcance Técnico |
| :---: | :--- | :--- |
| `03.1` | [Diseño y Escalado](03-escritorio-wayland-y-diseno/01-diseno-y-escalado.md) | Esquema tipado completo de las 32 opciones de `options.mySystem` (`modules/style.nix`), perfiles `low`/`balanced`/`full`, escalado Wayland 1.0, higiene GTK4/Qt5CT/Qt6CT/XSettingsd, Waybar declarativo, Rofi, SwayNC, SwayOSD, Hyprshell y Wlogout. |
| `03.2` | [Compositor Hyprland y Sesión](03-escritorio-wayland-y-diseno/02-compositor-hyprland-y-sesion.md) | Ciclo de arranque desde SDDM a `hyprland-session.target`, orden `source` de `hyprland.conf`, tokens Nix en `userprefs.conf`, `performance.conf`, reglas de ventana/opacidad/capas, `hypridle` (5 timeouts), `hyprlock`, `hyprpaper`, portales XDG y unidades `systemd --user`. |
| `03.3` | [Referencia de Atajos](03-escritorio-wayland-y-diseno/03-referencia-atajos.md) | Catálogo completo de atajos en `raw_configs/hypr/keybindings.conf`: lanzadores (`Super + A/B/E/L/M/O/P/T`), gestión de ventanas y grupos, mosaico flotante, portapapeles, capturas, multimedia/SwayOSD, workspaces, `Alt + Tab` en Hyprshell y remapeo `Right Ctrl` a `Super_R`. |

### 04. Desarrollo, Shell y CLI (`04-desarrollo-shell-y-cli/`)

| Código | Documento | Alcance Técnico |
| :---: | :--- | :--- |
| `04.1` | [Entorno Neovim](04-desarrollo-shell-y-cli/01-entorno-neovim.md) | Arquitectura modular de los 18 archivos en `raw_configs/nvim/`: `init.lua`, `lazy.nvim` con lockfile mutable en `stdpath("data")`, opciones, autocmds, API LSP nativa (14 servidores), `blink.cmp`, Treesitter (25 parsers), `conform.nvim`, `nvim-lint`, DAP, Neotest, Dadbod, Git, UI, IA y colisiones documentadas. |
| `04.2` | [Entorno Shell, CLI y DevSecOps](04-desarrollo-shell-y-cli/02-entorno-shell-cli-y-devsecops.md) | Configuración de `user.nix`, `home.nix`, `modules/shell.nix` y `modules/apps.nix`: Zsh, Starship, Tmux, FZF, Zoxide, Bat, Direnv, Git con firma SSH + Delta + `gh`, Alacritty, LSD, Fastfetch, Yazi, Sioyek, PCManFM-Qt, flags de navegadores, MIME, overrides `.desktop` y toolchain DevSecOps. |

### 05. Operaciones y Automatización (`05-operaciones-y-automatizacion/`)

| Código | Documento | Alcance Técnico |
| :---: | :--- | :--- |
| `05.1` | [Ecosistema de Scripts](05-operaciones-y-automatizacion/01-ecosistema-scripts.md) | Montaje FUSE de Google Drive en `~/.local/share/gdrive`, gestor `syncro` (targets `obsidian`, `meditaciones`, `ube` y filtros), `hypr-rotate`, `selector-libros.sh`, `ssh-ctl`, `vpn-ctl`, `sioyek`, wrappers inline de `modules/scripts.nix`, `./switch` y los 13 scripts internos de Hyprland. |
| `05.2` | [Runbooks Operativos](05-operaciones-y-automatizacion/02-runbooks-operaciones.md) | 11 procedimientos estándar (SOP): aprovisionamiento desde cero, creación de hosts desde `hosts/example/`, flujo GitOps, rollback/GC de Nix, respaldo Obsidian, diagnóstico PCManFM-Qt/FUSE, ciclo de parches, firma SSH/OAuth Rclone, e-Sword en Wine 10, rescate SSH y virtualización KVM/QEMU (`setup/modules/kvm.sh`). |
| `05.3` | [Pipeline Documental Académico](05-operaciones-y-automatizacion/03-pipeline-documental-academico.md) | Modelo bicanal de producción académica universitaria (UBE): canal formal APA 7 (`rubric-driven` + `python-docx`) y canal técnico tipográfico (`typst`), almacenamiento local y sincronización vía `syncro`. |

---

## 3. Mapa de Relaciones de la Biblioteca

```mermaid
graph TD
    Root["README.md (Raíz)"] --> MasterIndex["docs/00-indice-general.md"]

    subgraph "01-arquitectura-e-inventario/"
        MasterIndex --> D01["01-arquitectura-sistema.md"]
        MasterIndex --> D02["02-inventario-laptops.md"]
        MasterIndex --> D03["03-inventario-archivos-repositorio.md"]
    end

    subgraph "02-sistema-base-y-hardware/"
        MasterIndex --> D04["01-provisionamiento-base.md"]
        MasterIndex --> D05["02-gestion-gpu-amdgpu.md"]
        MasterIndex --> D06["03-gestion-energetica-y-estabilidad.md"]
    end

    subgraph "03-escritorio-wayland-y-diseno/"
        MasterIndex --> D07["01-diseno-y-escalado.md"]
        MasterIndex --> D08["02-compositor-hyprland-y-sesion.md"]
        MasterIndex --> D09["03-referencia-atajos.md"]
    end

    subgraph "04-desarrollo-shell-y-cli/"
        MasterIndex --> D10["01-entorno-neovim.md"]
        MasterIndex --> D11["02-entorno-shell-cli-y-devsecops.md"]
    end

    subgraph "05-operaciones-y-automatizacion/"
        MasterIndex --> D12["01-ecosistema-scripts.md"]
        MasterIndex --> D13["02-runbooks-operaciones.md"]
        MasterIndex --> D14["03-pipeline-documental-academico.md"]
    end
```

---

## 4. Navegación hacia la Raíz

* Guía de inicio rápido y comandos principales: **[Volver al README principal](../README.md)**.
