# Dotfiles — Desktop Infrastructure as Code (Debian + Hyprland + Nix Flakes)

Repositorio de configuración declarativa y reproducible para estaciones de trabajo Linux basadas en Debian 13 (Trixie) con compositor Wayland Hyprland. Combina aprovisionamiento idempotente del sistema base en Bash (Nivel 1), gestión inmutable del espacio de usuario mediante Nix Flakes y Home Manager Standalone (Nivel 2) y aislamiento de aplicaciones gráficas de terceros en Flatpak (Nivel 3).

El diseño separa la identidad personal en [`user.nix`](user.nix), los perfiles de hardware por equipo en [`hosts/`](hosts/) con auto-descubrimiento dinámico desde [`flake.nix`](flake.nix), los módulos declarativos en [`modules/`](modules/) y las plantillas base en [`raw_configs/`](raw_configs/) y [`setup/`](setup/).

---

## 1. Requisitos Previos y Compatibilidad

| Componente | Requisito | Uso |
| :--- | :--- | :--- |
| Sistema operativo | Debian 13 (Trixie) `x86_64` | Sistema base, kernel, drivers Mesa/AMDGPU, PipeWire, SDDM y Hyprland. |
| Nix | Nix con `experimental-features = nix-command flakes` | Evaluación de `flake.nix` y construcción del entorno de usuario. |
| Home Manager | Standalone (`github:nix-community/home-manager`) | Aplicación de perfiles mediante `./switch` (con bootstrapping automático vía `nix run`). |
| Utilidades base | `git`, `bash`, `sudo`, `curl` | Clonación del repositorio y ejecución de `setup/instalar.sh`. |

---

## 2. Inicio Rápido (Adaptar a Nuevo Usuario y Hardware)

1. **Clonar el repositorio y configurar identidad en [`user.nix`](user.nix):**
   ```bash
   git clone https://github.com/JorgeDoicela/dotfiles.git ~/dotfiles
   cd ~/dotfiles
   ```
   Edita `username`, `homeDirectory`, `defaultHost`, `gitName`, `gitEmail`, `gitSigningKey`, `gitSignCommits`, `kbLayout` y `kbOptions` en [`user.nix`](user.nix).

2. **Crear el perfil del equipo desde la plantilla [`hosts/example/`](hosts/example/):**
   ```bash
   cp -r hosts/example "hosts/$(hostname)"
   ```
   Ajusta `performanceProfile` (`low` / `balanced` / `full`) y parámetros de `mySystem` en `hosts/$(hostname)/default.nix`, la geometría en `monitors.conf` y los flags `ENABLE_*` (`1` = habilitar, `0` = omitir) en `system.conf`.

3. **Validar, aprovisionar Nivel 1 y desplegar Nivel 2:**
   ```bash
   bash ./setup/instalar.sh --dry-run
   sudo bash ./setup/instalar.sh
   git add user.nix "hosts/$(hostname)"
   nix flake check . && ./switch
   ```

> [!NOTE]
> En una laptop nueva sin Nix instalado, tras ejecutar `sudo bash ./setup/instalar.sh`, instala Nix (`sh <(curl -L https://install.determinate.systems/nix) install`) y ejecuta `./switch`; el wrapper invocará `home-manager` mediante `nix run` si aún no existe en `PATH`.

---

## 3. Comandos Principales y Ciclo de Vida

| Operación | Comando | Descripción |
| :--- | :--- | :--- |
| Aplicar configuración del host actual | `./switch` | Detecta `$(hostname)`, valida `hosts/<hostname>` y ejecuta `home-manager switch -b backup` (respaldando archivos preexistentes no gestionados). |
| Aplicar un perfil específico | `./switch jorge@jorge-terciaria` | Evalúa y activa un perfil explícito de `flake.nix`. |
| Validar sintaxis y evaluación Flake | `nix flake check .` | Verifica la evaluación de todos los perfiles auto-descubiertos en `hosts/`. |
| Previsualizar aprovisionamiento Nivel 1 | `bash ./setup/instalar.sh --host example --dry-run` | Muestra el plan resuelto de núcleo base y módulos opcionales sin modificar el sistema. |
| Instalar un módulo opcional aislado | `sudo bash ./setup/instalar.sh --only <modulo>` | Ejecuta únicamente un módulo de `setup/modules/` (`steam`, `wine`, `kvm`, `docker`, `dotnet`, `pseint`, `antigravity`, `netsec`, `vpn`). |
| Recolección de basura Nix Store | `nix-collect-garbage -d` | Elimina generaciones antiguas y libera espacio en `/nix/store/`. |

---

## 4. Perfiles Multi-Host Disponibles

[`flake.nix`](flake.nix) inspecciona dinámicamente `hosts/` (`builtins.readDir ./hosts`) y registra cada subdirectorio con `default.nix` como `<username>@<hostname>`, además del alias `<username>` hacia `userConfig.defaultHost`.

| Hostname | Perfil Flake | Hardware y Rol |
| :--- | :--- | :--- |
| `jorge-terciaria` | `.#jorge@jorge-terciaria` | Panel interno 1080p (`eDP-1`), `performanceProfile = "low"` (Matte Solid), iGPU Intel UHD 620 aislada con dGPU AMD en `D3cold`, TLP dedicado y los 9 módulos opcionales habilitados. |
| `jorge-secundaria` | `.#jorge@jorge-secundaria` | Dual display 768p (`HDMI-A-1`/`DP-1` + `eDP-1`), `performanceProfile = "balanced"`, 2 barras Waybar, `addreserved` de 228 px por franja dañada en `eDP-1`, 6 módulos opcionales activos (`KVM=0`, `NETSEC=0`). |
| `example` | `.#jorge@example` | Plantilla genérica ligera (1080p, `performanceProfile = "low"`, todos los módulos opcionales en `0`) validada continuamente en CI. |
| *(Default)* | `.#jorge` | Alias hacia `userConfig.defaultHost` (`jorge-terciaria`). |

---

## 5. Estructura Macro del Repositorio

```text
dotfiles/
├── flake.nix                  # Entrada Nix Flakes y auto-descubrimiento dinámico de hosts
├── flake.lock                 # Fijación criptográfica de revisiones (nixpkgs y home-manager)
├── user.nix                   # Identidad personal centralizada (usuario, Git, teclado)
├── home.nix                   # Configuración común de Home Manager (PATH, variables, paquetes base)
├── switch                     # Wrapper operativo para home-manager switch con validación de host
├── .github/workflows/ci.yml   # Pipeline CI (nix flake check, bash -n, shellcheck, Python AST, dry-run)
├── docs/                      # Biblioteca documental modular Docs-as-Code (00-indice-general.md + 01- a 05-)
├── hosts/                     # Perfiles por máquina (jorge-terciaria, jorge-secundaria, example)
├── modules/                   # Módulos Home Manager (style, desktop, apps, shell, scripts)
├── setup/                     # Aprovisionamiento Nivel 1 Debian (instalar.sh, aplicar-grub-sddm.sh, 8 modules/, etc/, amdgpu/, keyrings/, sddm/, themes/)
└── raw_configs/               # Plantillas y configuraciones de usuario (hypr, nvim, waybar, rofi, swaync, scripts, rclone, cli)
```

---

## 6. Documentación Técnica (Docs-as-Code)

La documentación técnica completa del repositorio se organiza en 5 carpetas temáticas numeradas y se centraliza en el catálogo maestro:

**[Catálogo Maestro de Documentación Técnica (`docs/00-indice-general.md`)](docs/00-indice-general.md)**

| Dominio | Documentos Incluidos |
| :--- | :--- |
| **`01-arquitectura-e-inventario/`** | [Arquitectura del Sistema](docs/01-arquitectura-e-inventario/01-arquitectura-sistema.md), [Inventario de Laptops](docs/01-arquitectura-e-inventario/02-inventario-laptops.md), [Inventario de Archivos del Repositorio](docs/01-arquitectura-e-inventario/03-inventario-archivos-repositorio.md). |
| **`02-sistema-base-y-hardware/`** | [Aprovisionamiento Base](docs/02-sistema-base-y-hardware/01-provisionamiento-base.md), [Gestión de GPU AMD e Híbrida](docs/02-sistema-base-y-hardware/02-gestion-gpu-amdgpu.md), [Gestión Energética y Estabilidad](docs/02-sistema-base-y-hardware/03-gestion-energetica-y-estabilidad.md). |
| **`03-escritorio-wayland-y-diseno/`** | [Diseño y Escalado](docs/03-escritorio-wayland-y-diseno/01-diseno-y-escalado.md), [Compositor Hyprland y Sesión](docs/03-escritorio-wayland-y-diseno/02-compositor-hyprland-y-sesion.md), [Referencia de Atajos](docs/03-escritorio-wayland-y-diseno/03-referencia-atajos.md). |
| **`04-desarrollo-shell-y-cli/`** | [Entorno Neovim](docs/04-desarrollo-shell-y-cli/01-entorno-neovim.md), [Entorno Shell, CLI y DevSecOps](docs/04-desarrollo-shell-y-cli/02-entorno-shell-cli-y-devsecops.md). |
| **`05-operaciones-y-automatizacion/`** | [Ecosistema de Scripts](docs/05-operaciones-y-automatizacion/01-ecosistema-scripts.md), [Runbooks Operativos](docs/05-operaciones-y-automatizacion/02-runbooks-operaciones.md), [Pipeline Documental Académico](docs/05-operaciones-y-automatizacion/03-pipeline-documental-academico.md). |

---

## 7. Seguridad de Secretos y Licencia

* **Política de Secretos:** Ninguna clave privada SSH, token OAuth de `rclone`, credencial de GitHub CLI (`~/.config/gh/hosts.yml`), cadena de conexión `$DB_UI_CONNECTIONS` ni nota personal confidencial debe versionarse en este repositorio. Los secretos residen exclusivamente en el espacio mutable local o en el keyring del sistema (`gnome-keyring`).
* **Licencia:** Distribuido bajo licencia MIT. Ver [`LICENSE`](LICENSE).
