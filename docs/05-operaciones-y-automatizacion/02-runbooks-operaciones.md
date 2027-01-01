# 05.2 — Runbooks y Procedimientos Operativos (SOP)

Este documento contiene los manuales de procedimiento estándar (*Standard Operating Procedures*) para la administración de las laptops.

---

## Runbook 1: Aprovisionamiento de una Laptop desde Cero

Sigue estos pasos en una máquina recién formateada con Debian GNU/Linux:

### Paso 1: Asignar Hostname y Resolución Local
Identifica si la máquina será `jorge-secundaria`, `jorge-terciaria` o un nuevo host:
```bash
# Ejemplo para jorge-secundaria:
sudo hostnamectl set-hostname jorge-secundaria
sudo sed -i 's/127.0.1.1.*/127.0.1.1\tjorge-secundaria/' /etc/hosts
```

### Paso 2: Clonar Repositorio y Aprovisionar Sistema Base
```bash
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"
git clone https://github.com/JorgeDoicela/dotfiles.git "$DOTFILES_DIR"
cd "$DOTFILES_DIR"
sudo bash ./setup/instalar.sh
```
*Este paso configura el núcleo base (repositorios, TLP, GRUB silencioso, SDDM, servicios GPU AMD) y los módulos opcionales declarados en `hosts/<hostname>/system.conf` (puedes inspeccionar el plan antes con `bash ./setup/instalar.sh --dry-run` o añadir módulos con `--with-<mod>` / `--only <mod>`).*

> [!NOTE]
> **Adaptación a otro usuario o cambio de `defaultHost`:** Si el repositorio se despliega con un usuario distinto o se desea cambiar el host predeterminado, editar únicamente [user.nix](../../user.nix) (`username`, `homeDirectory`, `defaultHost`, `gitName`, `gitEmail`, `gitSigningKey`, `gitSignCommits`, `kbLayout` y `kbOptions`) antes de ejecutar `./switch`. Si cambia el usuario Linux, ajustar también `AllowUsers` en [setup/etc/ssh-hardening.conf](../../setup/etc/ssh-hardening.conf).

### Paso 3: Instalar Nix (Determinate Systems Installer)
Ejecuta el instalador oficial recomendado:
```bash
sh <(curl -L https://install.determinate.systems/nix) install
```
*Cierra y reabre tu terminal o ejecuta `source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh` para cargar las variables.*

### Paso 4: Desplegar el Perfil Declarativo de Home Manager
Desde la raíz del repositorio, ejecuta el wrapper unificado:
```bash
./switch
```
*El script detectará automáticamente el hostname local, validará que exista en `hosts/`, inyectará `-b backup` por defecto (si no se especifica otro flag `-b`/`--backup`) para respaldar archivos preexistentes no gestionados como `*.backup` y ejecutará Home Manager (haciendo uso automático de `nix run` si el comando `home-manager` aún no está en el `PATH`).*

### Paso 5: Despliegue de Herramientas de Desarrollo y CLI Autónomas
Tras la activación de Home Manager, `antigravity-app` queda instalada y actualizada desde el repositorio APT cuando el host habilita `ENABLE_ANTIGRAVITY=1` en `hosts/<hostname>/system.conf` (o mediante `sudo bash ./setup/instalar.sh --only antigravity`). Para los componentes standalone restantes:

1. **Instalar Antigravity CLI (`agy`) en Nivel 1 (`/opt/agy/` sobre SSD):**
   ```bash
   curl -fsSL https://antigravity.google/cli/install.sh | bash
   sudo mkdir -p /opt/agy
   sudo install -m 755 ~/.local/bin/agy /opt/agy/agy
   sudo ln -sfn /opt/agy/agy /usr/local/bin/agy
   rm -f ~/.local/bin/agy
   ```
   *Al alojar el binario en `/opt/agy/agy` sobre la partición SSD raíz, el arranque en frío toma < 0.5 s y las actualizaciones posteriores se aplican con `sudo agy update`.*

2. **Desplegar o actualizar Antigravity IDE (Standalone) en `/opt/antigravity-ide/`:**
   Si el paquete `Antigravity IDE.tar.gz` se encuentra en `~/Descargas`:
   ```bash
   TMP_IDE=$(mktemp -d)
   tar -xzf ~/Descargas/"Antigravity IDE.tar.gz" -C "$TMP_IDE"
   sudo rm -rf /opt/antigravity-ide
   sudo mv "$TMP_IDE/Antigravity IDE" /opt/antigravity-ide
   sudo chown -R root:root /opt/antigravity-ide
   sudo chmod 4755 /opt/antigravity-ide/chrome-sandbox
   sudo ln -sfn /opt/antigravity-ide/antigravity-ide /usr/local/bin/antigravity-ide
   rm -rf "$TMP_IDE"
   ```
   *(El enlace `/usr/local/bin/antigravity-ide`, los permisos de `chrome-sandbox` y el lanzador `/usr/share/applications/antigravity-ide.desktop` también quedan asegurados de forma idempotente por `sudo bash ./setup/instalar.sh --only antigravity`).*

3. **Aplicaciones `.deb` externas opcionales (fuera de repositorios Debian):**
   Para equipos de trabajo donde se requieran **Obsidian**, **Zoom Workplace** u **ONLYOFFICE Desktop Editors**, descargar el paquete `.deb` oficial de su sitio y desplegarlo con resolución automática de dependencias:
   ```bash
   sudo apt install -y ./obsidian_*.deb ./zoom_amd64.deb ./onlyoffice-desktopeditors_amd64.deb
   ```
   *(El wrapper `~/.local/bin/zoom`, su lanzador `Zoom.desktop` y los enlaces `zoommtg://` ya quedan configurados automáticamente por Home Manager).*

4. **Orca IDE (`orca.dev` — AppImage standalone en `/opt/orca-ide`, opcional):**
   Al distribuirse como `.AppImage` externo desde `https://orca.dev` sin repositorio APT fijo, se despliega en `/opt/orca-ide/` (partición raíz `/` en SSD) para habilitar el atajo `Super + T` y su entrada en Rofi:
   ```bash
   sudo mkdir -p /opt/orca-ide
   sudo mv ~/Descargas/orca-linux.AppImage /opt/orca-ide/orca-linux.AppImage
   sudo chown -R root:root /opt/orca-ide && sudo chmod 0755 /opt/orca-ide/orca-linux.AppImage
   sudo ln -sfn /opt/orca-ide/orca-linux.AppImage /usr/local/bin/orca-ide
   ```
   *(Opcionalmente extraer `orca-ide.png` con `--appimage-extract orca-ide.png` hacia `/usr/share/pixmaps/orca-ide.png` y crear `/usr/share/applications/orca-ide.desktop` apuntando a `/usr/local/bin/orca-ide %U`).*

---

## Runbook 2: Agregar una Nueva Laptop al Repositorio

El motor de **auto-descubrimiento dinámico** en [flake.nix](../../flake.nix) registra automáticamente cualquier subdirectorio creado en `hosts/`, por lo que añadir un nuevo host no requiere modificar `flake.nix`:

1. **Copiar la plantilla oficial [hosts/example](../../hosts/example):**
   ```bash
   cp -r hosts/example "hosts/<nuevo-host>"
   ```
   *(Reemplazar `<nuevo-host>` por el hostname exacto devuelto por `hostname`, por ejemplo `jorge-cuarta`).*

2. **Ajustar la configuración del host en `hosts/<nuevo-host>/default.nix`** (basada en [hosts/example/default.nix](../../hosts/example/default.nix)):
   ```nix
   { ... }:
   {
     mySystem = {
       # Perfil de rendimiento: "low" (sin blur/animaciones), "balanced" o "full"
       performanceProfile = "low";

       # Escala tipográfica (estándar 1080p: 11 / 24 / 13px; compacto 768p: 9 / 20 / 11px)
       fontSize = 11;
       cursorSize = 24;
       waybarFontSize = "13px";
       rofiFontSize = "10";
       rofiWidth = "600px";
       rofiHeight = "350px";
       browserScale = "1";

       # Estética de bordes en Hyprland (2 para 1080p+, 1 para 768p)
       hyprBorderSize = 2;
       hyprActiveBorder = "rgba(ffffffc6)";
     };

     # Enlace declarativo de monitores (opcional: si se omite aplica fallback 1.0 automático)
     xdg.configFile."hypr/monitors.conf".source = ./monitors.conf;
   }
   ```
   *(Nota: Waybar se genera automáticamente a partir de la barra base declarativa en `mySystem.waybarConfig`. Si la máquina usa una sola pantalla estándar, no requiere configuraciones adicionales de barra).*

3. **Ajustar `hosts/<nuevo-host>/monitors.conf` y `hosts/<nuevo-host>/system.conf`:**
   Declara la geometría del panel en `monitors.conf` a escala nativa `1` (si se omite, `modules/desktop.nix` aplica el fallback `monitor = , preferred, auto, 1`):
   ```ini
   monitor = eDP-1, preferred, auto, 1
   monitor = , preferred, auto, 1
   ```
   Y declara las 8 capacidades opcionales de Nivel 1 en `hosts/<nuevo-host>/system.conf` (basado en [hosts/example/system.conf](../../hosts/example/system.conf); en equipos de pocos recursos basta omitir el archivo o mantener los módulos en `0`):
   ```bash
   ENABLE_STEAM=0        # Steam + soporte multiarch i386
   ENABLE_WINE=0         # Wine + winetricks
   ENABLE_KVM=0          # KVM/QEMU + libvirt + virt-manager
   ENABLE_DOCKER=0       # Docker Engine + docker-compose-plugin
   ENABLE_DOTNET=0       # .NET SDK
   ENABLE_PSEINT=0       # PSeInt
   ENABLE_ANTIGRAVITY=0  # Repositorio APT antigravity-app
   ENABLE_NETSEC=0       # wireshark, tshark, adb
   ```
   *(Si el nuevo equipo será el host por defecto del usuario, actualizar también `defaultHost` en [user.nix](../../user.nix)).*

4. **Verificar que el Flake detecte el host y valide sin errores:**
   ```bash
   git add "hosts/<nuevo-host>"
   nix flake check .
   ```

5. **Aplicar en la nueva máquina:**
   ```bash
   sudo bash ./setup/instalar.sh
   ./switch
   ```

---

## Runbook 3: Flujo Diario de Sincronización GitOps

Para mantener todas las laptops sincronizadas y evitar derivas de configuración:

```mermaid
sequenceDiagram
    participant LaptopA as Laptop A (Origen)
    participant Git as GitHub (Origin)
    participant LaptopB as Laptop B (Destino)

    LaptopA->>LaptopA: Edita dotfiles en directorio del repo
    LaptopA->>LaptopA: ./switch
    LaptopA->>Git: git commit && git push origin main
    Note over LaptopB: En la otra laptop
    LaptopB->>Git: git pull origin main
    LaptopB->>LaptopB: ./switch
```

1. Realiza los cambios en tu laptop actual.
2. Aplica y prueba localmente desde el repositorio con:
   ```bash
   ./switch
   ```
3. Sube los cambios a Git:
   ```bash
   git add .
   git commit -m "feat(modulo): descripcion concisa del cambio"
   git push origin main
   ```
4. En tus demás laptops, ejecuta desde el repositorio:
   ```bash
   git pull origin main
   ./switch
   ```
   > [!IMPORTANT]
   > Si los commits descargados modifican archivos de **Nivel 1** (`setup/instalar.sh`, `setup/modules/*.sh`, `setup/etc/*`, `hosts/<host>/system.conf`, SSH, UFW, TLP, GRUB/SDDM o repositorios APT), ejecutar también el provisionamiento idempotente antes o después de `./switch`:
   > ```bash
   > sudo bash ./setup/instalar.sh
   > ```
   *Home Manager recargará automáticamente los servicios de usuario de systemd (como `rclone-gdrive.service`). Para verificar el estado:*
   ```bash
   systemctl --user status rclone-gdrive.service
   ls -la ~/Drive
   ```
   *Si deseas sincronizar tus carpetas locales offline (ej. Obsidian):*
   ```bash
   syncro
   ```

---

## Runbook 4: Rollback y Limpieza del Nix Store

### Revertir a una Generación Anterior (Rollback)
Si un cambio introducido rompe algún componente visual o funcionalidad:
```bash
# Listar las generaciones anteriores registradas:
home-manager generations

# Activar una generación específica anterior:
/nix/store/<hash>-home-manager-generation/activate
```

### Liberar Espacio en Disco (Garbage Collection)
Con el tiempo, el Nix Store retiene paquetes de generaciones anteriores. Para eliminarlos y recuperar espacio:
```bash
# Eliminar generaciones anteriores y limpiar paquetes huérfanos:
nix-collect-garbage -d
```

---

## Runbook 5: Vinculación Multidispositivo de la Bóveda Obsidian en GitHub Privado

Este runbook detalla el procedimiento para enlazar una laptop secundaria o nuevo equipo a la bóveda privada versionada en GitHub (`git@github.com:JorgeDoicela/vida_de_jorge.git`).

### 1. Modelo de Redundancia y Aislamiento Dual
* **Capa Activa (Sincronización en Caliente):**
  * **Linux:** Sincronización continua y bidireccional mediante `syncro` (Rclone Bisync). Excluye estrictamente `.git/**` mediante [syncro-filters.txt](../../raw_configs/rclone/syncro-filters.txt).
  * **Windows:** Sincronización mediante Google Drive for Desktop operando directamente sobre la unidad virtual `G:\` sin intermediarios.
  * **Android:** Sincronización bidireccional mediante FolderSync con exclusión de `.obsidian/workspace*.json` y `.git/**`.
* **Capa Histórica (GitHub Privado):** Respaldo versionado bajo demanda de hitos de estudio o notas consolidadas en `git@github.com:JorgeDoicela/vida_de_jorge.git`.
* **Regla de Operación:** Queda prohibido el uso de plugins de Git con temporizadores automáticos en segundo plano (como `obsidian-git`). Los respaldos Git se realizan manualmente bajo demanda al concluir sesiones de trabajo para evitar bloqueos de archivos (`.git/index.lock`) o duplicados concurrentes.

---

### 2. Procedimiento de Vinculación en Linux (Debian + Syncro)

Ejecuta estos pasos una sola vez en cualquier laptop secundaria una vez que `syncro obsidian` haya descargado las notas de Google Drive:

#### Paso 1: Navegar a la bóveda local
```bash
cd "$HOME/Documentos/Vida de Jorge"
```

#### Paso 2: Inicializar el repositorio y registrar el remoto oficial
```bash
# Inicializar repositorio en rama 'main':
git init -b main

# Enlazar el repositorio privado remoto via SSH:
git remote add origin git@github.com:JorgeDoicela/vida_de_jorge.git
```

#### Paso 3: Sincronizar el árbol de trabajo sin alterar notas locales
```bash
# Descargar el historial remoto sin tocar archivos en disco:
git fetch origin

# Alinear el puntero local HEAD al último commit remoto:
git reset --mixed origin/main
```

> [!NOTE]
> `git reset --mixed origin/main` indexa los archivos de trabajo locales contra el commit más reciente de GitHub sin modificar ni eliminar ninguna nota. 

#### Paso 4: Comprobación de integridad
```bash
git status
```
La salida debe confirmar el árbol limpio:
```text
En la rama main
Tu rama está actualizada con 'origin/main'.

nada para hacer commit, el árbol de trabajo está limpio
```

---

### 3. Procedimiento de Vinculación en Windows (Google Drive Desktop Directo)

En estaciones de trabajo Windows, Google Drive for Desktop opera sobre una unidad virtual (por ejemplo `G:`). Se opera de forma directa y nativa sobre dicha unidad sin requerir duplicación de almacenamiento ni enlaces intermedios. Las rutas mostradas a continuación corresponden a un ejemplo del entorno Windows del usuario; ajustar la letra de unidad y el nombre de la carpeta si difieren.

#### Paso 1: Verificar disponibilidad sin conexión en Google Drive
1. En las preferencias de Google Drive para ordenadores, asegurar el modo **Transmitir archivos (Stream files)** (asigna la unidad `G:`).
2. En el explorador, navegar a `G:\Mi unidad\Documents\`.
3. Clic derecho sobre `Vida de Jorge` > **Acceso sin conexión** > **Disponible sin conexión**.

#### Paso 2: Inicializar Git y vincular remoto oficial en PowerShell
Abre PowerShell y ejecuta:
```powershell
cd "G:\Mi unidad\Documents\Vida de Jorge"

# Inicializar repositorio en rama main:
git init -b main

# Enlazar origen remoto vía HTTPS (utiliza Git Credential Manager de Windows):
git remote add origin https://github.com/JorgeDoicela/vida_de_jorge.git

# Descargar historial remoto:
git fetch origin

# Alinear el HEAD local al commit remoto sin alterar notas en disco:
git reset --mixed origin/main

# Configurar seguimiento de rama:
git branch --set-upstream-to=origin/main main
```

#### Paso 3: Verificación de exclusiones
Comprobar que `git status` no reporte archivos efímeros de interfaz:
```powershell
git status
```
#### Paso 4 (Opcional Avanzado): Aislamiento de base de datos con `--separate-git-dir`
Si Google Drive Desktop intenta sincronizar continuamente los binarios en `.git/objects/`, se puede externalizar la base de datos fuera de Drive:
```powershell
git -C "G:\Mi unidad\Documents\Vida de Jorge" init --separate-git-dir="C:\Users\$env:USERNAME\.git-repos\vida_de_jorge.git"
```

---

### 4. Configuración en Dispositivos Móviles Android (FolderSync)

Dado que Obsidian en Android requiere acceso al almacenamiento físico local (`/storage/emulated/0/...`), la sincronización continua se realiza mediante la aplicación **FolderSync**.

#### Paso 1: Vincular la Cuenta en FolderSync
Vincular tu cuenta de Google Drive (*Cuentas* > *Añadir cuenta* > *Google Drive*).

#### Paso 2: Crear el Par de Carpetas (*Folderpair*)
* **Tipo de sincronización:** Bidireccional (*Two-way*).
* **Carpeta remota:** `Documents/Vida de Jorge`.
* **Carpeta local:** `/Documents/Vida de Jorge` (en el almacenamiento interno de tu móvil).
* **Sincronizar subcarpetas:** ACTIVADO.
* **Sincronizar archivos ocultos:** ACTIVADO (requerido para plugins y snippets en `.obsidian`).
* **Sincronizar eliminaciones:** ACTIVADO.
* **Usar esquema de archivos temporales:** DESACTIVADO (evita creación de archivos `.tmp` residuales).
* **Sincronización instantánea:** DESACTIVADO (ahorra batería; sincronizar bajo demanda o al abrir la app).
* **Gestión de conflictos:** Sobrescribir el archivo más antiguo (*Overwrite oldest*).

#### Paso 3: Filtros de Exclusión Obligatorios
En la pestaña **Filtros** del par de carpetas, añadir las reglas para evitar colisiones:
* Excluir: `workspace.json`
* Excluir: `workspace-mobile.json`
* Excluir: `cache/**`
* Excluir: `.git/**`
* Excluir: `*.conflict*`

---

### 5. Flujo Operativo Posterior
Cualquier equipo vinculado (Linux o Windows) puede sincronizar o respaldar la bóveda:

* **Para consolidar un respaldo hacia GitHub (Manual / Bajo Demanda):**
  ```bash
  # En Linux:
  cd "$HOME/Documentos/Vida de Jorge"
  # En Windows (PowerShell — ruta de ejemplo del entorno Windows del usuario):
  # cd "G:\Mi unidad\Documents\Vida de Jorge"

  git add .
  git commit -m "docs: consolidacion de notas"
  git push
  ```

* **Para descargar novedades subidas desde otra máquina:**
  ```bash
  git pull
  ```

---

## Runbook 6: Diagnóstico y Mantenimiento del Explorador de Archivos y Puntos FUSE

Si el gestor de archivos o la interfaz experimentan bloqueos tras desconexiones abruptas de red o suspensión del sistema:

### 1. Auditoría del Estado de Servicios y Procesos
```bash
# Comprobar el estado del montaje FUSE de Google Drive:
systemctl --user status rclone-gdrive.service

# Comprobar instancias activas del explorador y demonios auxiliares VFS:
ps aux | grep -Ei 'pcmanfm-qt|gvfs'
```

### 2. Reinicio Limpio del Explorador y Caché de Miniaturas
```bash
# Terminar instancias residuales o colgadas:
killall -9 pcmanfm-qt 2>/dev/null || true

# Purgar caché de miniaturas fallidas en disco local:
rm -rf ~/.cache/thumbnails/fail/*
```

### 3. Comprobación de Políticas Inmutables en PCManFM-Qt
Confirma que las directivas declarativas de aislamiento FUSE están activas en el symlink de Nix:
```bash
grep -E 'ThumbnailLocalFilesOnly|PlacesNetwork|MountOnStartup' ~/.config/pcmanfm-qt/default/settings.conf
# Salida esperada:
# ThumbnailLocalFilesOnly=true
# PlacesNetwork=false
# MountOnStartup=false
```

---

## Runbook 7: Ciclo de Actualización de Seguridad y Parches de Dependencias

Cuando se publiquen boletines de seguridad para runtimes o herramientas de desarrollo (ej. parche de CVEs en Node.js, OpenSSL o Neovim):

### 1. Diagnóstico de Versión Activa
```bash
# Consultar versión actual del binario gobernado por Nix:
node -v
pnpm -v
```

### 2. Actualización de Canales en el Lockfile
Actualiza el input de `nixpkgs` hacia el último commit del canal `nixos-unstable`:
```bash
cd "${DOTFILES_DIR:-$HOME/dotfiles}"
nix flake update nixpkgs
```

### 3. Validación de Compilación de la Flota
Verifica que la actualización no rompa ninguna configuración de las laptops:
```bash
nix flake check .
```

### 4. Despliegue en la Máquina Activa
Aplica la nueva generación:
```bash
./switch
```

### 5. Verificación de Versión Parcheada
```bash
node -v   # Confirma la versión mitigada (ej. v22.23.4)
```

### 6. Procedimiento de Rollback Inmediato
Si una actualización introduce regresiones inesperadas en alguna herramienta:
```bash
# Restaurar el lockfile anterior en Git:
git checkout flake.lock

# O volver a una generación anterior de Home Manager:
~/.local/state/nix/profiles/home-manager-*-link/activate
```

---

## Runbook 8: Identidad Criptográfica en GitHub (SSH Signing) y OAuth Privado de Rclone

Ninguna credencial, token ni llave privada se versiona en `dotfiles`. Los siguientes procedimientos se ejecutan una sola vez en las plataformas externas y en el almacenamiento local mutable del usuario.

### 1. Habilitar Insignia `Verified` en GitHub (Firma SSH de Commits)
Git ya firma automáticamente los commits locales con `~/.ssh/id_ed25519_github` mediante [modules/shell.nix](../../modules/shell.nix). Para que GitHub valide las firmas:
1. Imprimir la llave pública local:
   ```bash
   cat ~/.ssh/id_ed25519_github.pub
   ```
2. En **GitHub -> Settings -> SSH and GPG keys -> New SSH key**, seleccionar **Key type: Signing Key**, pegar la llave pública y guardar.
3. GitHub validará de forma retroactiva todos los commits firmados previamente con esa llave.

### 2. Configurar `client_id` OAuth Propio para Google Drive (`rclone`)
Evita el retiro del `client_id` compartido de `rclone` en 2026 y elimina el *rate-limiting* global en `~/Drive` y `syncro`. Las credenciales residen únicamente en `~/.config/rclone/rclone.conf` (fuera de Git y Nix):
1. En **Google Cloud Console**, crear un proyecto personal (ej. `rclone-drive`), habilitar **Google Drive API**, configurar la pantalla de consentimiento OAuth (modo *Testing*, agregando tu correo como usuario de prueba) y crear una credencial **OAuth client ID -> Desktop app**.
2. Ejecutar en terminal:
   ```bash
   rclone config
   ```
   Seleccionar `e` (*Edit*) sobre el remoto `gdrive`, ingresar `client_id` y `client_secret`, y completar la reautorización en el navegador.
3. Reiniciar el servicio FUSE para aplicar la nueva cuota exclusiva:
   ```bash
   systemctl --user restart rclone-gdrive.service
   ```

---

## Runbook 9: Despliegue y Operación de e-Sword 12.2.0 en Wine 10 (Wayland Nativo)

Para replicar **e-Sword 12.2.0** de forma limpia y estable en cualquiera de tus máquinas Linux con Hyprland:

### 1. Crear un Prefix `win32` Virgen (Sin Overrides Legacy)
No instalar DLLs antiguas de Windows 2000/XP vía `winetricks` (`riched20`, `msxml3`), ya que las implementaciones internas de Wine 10.0 evitan bloqueos COM:
```bash
WINEPREFIX="$HOME/.wine-esword" WINEARCH=win32 wineboot --init
WINEPREFIX="$HOME/.wine-esword" wineserver -w
```

### 2. Instalar e-Sword 12.2.0 y Limpiar Lanzador Duplicado de Wine
```bash
WINEPREFIX="$HOME/.wine-esword" WINEARCH=win32 wine ~/Descargas/e-sword_1220_setup.exe
rm -rf ~/.local/share/applications/wine/Programs/e-Sword ~/Escritorio/e-Sword* ~/Desktop/e-Sword*
update-desktop-database ~/.local/share/applications
```

### 3. Ejecución en Wayland Nativo y Reglas Operativas
* Lanzar siempre mediante `~/.local/bin/esword` (o desde Rofi `Super + Space -> e-Sword`). El wrapper purga `DISPLAY` (`env -u DISPLAY`) para forzar el driver nativo **`winewayland.drv`** (`xwayland=False`), evitando el bucle XWayland (`recvmsg EAGAIN`) que congela la pantalla de carga.
* **Tema visual:** Mantener el tema por defecto de e-Sword (evitar cambiar skins `.cjstyles` bajo Wine, ya que pueden bloquear los controles ActiveX).
* **Cierre de emergencia:** Si alguna instancia queda retenida, terminar el servidor del prefix aislado sin afectar otros programas:
  ```bash
  WINEPREFIX="$HOME/.wine-esword" wineserver -k
  ```

### 4. Estándar para Otras Aplicaciones Windows en Wine (Un Prefix por Aplicación)
No mezclar múltiples aplicaciones en el prefix genérico `~/.wine` para evitar conflictos de DLLs y registro entre programas:
1. **Crear un prefix aislado por aplicación** (`WINEARCH=win64` para apps modernas de 64 bits; `WINEARCH=win32` para apps legacy de 32 bits):
   ```bash
   WINEPREFIX="$HOME/.wine-<app>" WINEARCH=win64 wineboot --init
   WINEPREFIX="$HOME/.wine-<app>" WINEARCH=win64 wine /ruta/al/instalador.exe
   ```
2. **Instalar dependencias únicamente dentro del prefix afectado:** Cuando una aplicación solicite runtimes específicos (fuentes, Visual C++, DirectX 9/10/11 en apps 3D), instalarlos aislados con `winetricks` sin tocar el resto del sistema:
   ```bash
   WINEPREFIX="$HOME/.wine-<app>" winetricks corefonts vcrun2022
   # Solo si una aplicación 3D fuera de Steam requiere DirectX sobre Vulkan:
   WINEPREFIX="$HOME/.wine-<app>" winetricks dxvk
   ```
3. **Priorizar Wayland nativo:** Probar primero con `env -u DISPLAY WINEPREFIX="$HOME/.wine-<app>" wine ...` (`winewayland.drv`). Si una aplicación presenta fallos gráficos bajo Wayland, omitir `env -u DISPLAY` para delegar a XWayland.
4. **Higiene de lanzadores:** Eliminar accesos directos redundantes generados por Wine en `~/.local/share/applications/wine/` y, para aplicaciones recurrentes, declarar su wrapper (*Raise or Launch*) y lanzador `.desktop` en [modules/scripts.nix](../../modules/scripts.nix).
5. **Criterio de escalado (sin parches):** Para juegos utilizar Steam + Proton; para software Windows con drivers de kernel o dependencias altamente acopladas al SO, utilizar una máquina virtual en KVM/QEMU + `virt-manager` (Runbook 11) en lugar de forzar workarounds en Wine.

---

## Runbook 10: Acceso Remoto Endurecido, Control Diario (`ssh-ctl`) y Rescate por SSH en LAN

Este procedimiento documenta la operación del servidor SSH endurecido, el firewall `ufw` con limitación de tasa (*rate-limiting*) y el protocolo de recuperación remota ante fallos de la sesión gráfica (Hyprland/Wayland) o rotura física de pantalla.

### 1. Política de Seguridad SSH y Firewall (`setup/etc/ssh-hardening.conf` + `ufw`)

El aprovisionamiento base ([setup/instalar.sh](../../setup/instalar.sh)) instala `openssh-server` y `ufw`, despliega [ssh-hardening.conf](../../setup/etc/ssh-hardening.conf) en `/etc/ssh/sshd_config.d/99-hardening.conf`, valida la sintaxis con `sshd -t` y habilita `ssh.service` al arranque.

| Contexto de Origen | Directiva `sshd` Efectiva | Regla `ufw` (`22/tcp`) | Comportamiento |
| :--- | :--- | :--- | :--- |
| **Externo / Internet** | `PasswordAuthentication no`, `AuthenticationMethods publickey` | `DENY IN` (política por defecto) | Tráfico bloqueado por firewall; incluso si se expusiera el puerto, `sshd` exige llave pública exclusivamente. |
| **LAN Privada RFC 1918 y Loopback** (`127.0.0.1`, `::1`, `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) | `PasswordAuthentication yes`, `AuthenticationMethods publickey password` | `LIMIT IN` (agnóstico de interfaz Wi-Fi/Ethernet) | Acepta llave pública o contraseña; `ufw limit` bloquea automáticamente IPs que inicien 6 o más conexiones en 30 segundos. |
| **Global (todos los orígenes)** | `PermitRootLogin no`, `AllowUsers jorge`, `PermitEmptyPasswords no`, `MaxAuthTries 3`, `LoginGraceTime 30` | `default deny incoming`, `default allow outgoing` | Prohibición de acceso `root`, cifrado moderno (`chacha20-poly1305`, `aes256-gcm`, `curve25519-sha256`) y registro `LogLevel VERBOSE`. |

```mermaid
flowchart TD
    Client["Cliente SSH entrante (puerto 22/tcp)"] --> UFW{"UFW: origen en RFC 1918?"}
    UFW -- "No" --> Drop["Paquete descartado (default deny)"]
    UFW -- "Si" --> Rate{"UFW limit: >= 6 intentos en 30s?"}
    Rate -- "Si" --> Throttle["Bloqueo temporal automatico"]
    Rate -- "No" --> SSHD["sshd (99-hardening.conf)"]
    SSHD --> UserCheck{"Usuario == jorge y no root?"}
    UserCheck -- "No" --> Reject["Conexion rechazada"]
    UserCheck -- "Si" --> Match{"Match Address RFC 1918 / loopback?"}
    Match -- "No" --> PubOnly["Solo publickey"]
    Match -- "Si" --> DualAuth["publickey O password (MaxAuthTries 3)"]
    PubOnly --> Shell["Sesion interactiva"]
    DualAuth --> Shell
```

### 2. Operación Diaria con `ssh-ctl`

El script declarativo [ssh-ctl](../../raw_configs/scripts/ssh-ctl) (enlazado en `~/.local/bin/ssh-ctl`) permite gestionar `ssh.service` sin memorizar comandos largos ni deshabilitar la vía de rescate tras reinicio:

| Comando | Acción sobre `ssh.service` | Estado tras reinicio | Caso de uso |
| :--- | :--- | :--- | :--- |
| `ssh-ctl` / `ssh-ctl status` | Solo lectura | Sin cambios | Consultar estado del servicio y obtener `ssh jorge@<IP>` para todas las interfaces IPv4 activas. |
| `ssh-ctl on` | `sshd -t` + `systemctl enable --now ssh` | Activo (`enabled`) | Reactivar SSH y asegurar disponibilidad al arranque. |
| `ssh-ctl off` | `systemctl stop ssh` | Activo (`enabled`) | Cerrar el puerto 22 durante la sesión actual en redes Wi-Fi públicas sin perder el rescate tras reinicio. |
| `ssh-ctl toggle` | Alterna `on` / `off` | Activo (`enabled`) | Cambio rápido de estado en la sesión actual. |
| `ssh-ctl disable` | `systemctl disable --now ssh` | Inactivo (`disabled`) | Apagado persistente incluso después de reiniciar. |

> [!WARNING]
> Las redes Wi-Fi públicas o no confiables (universidades, cafeterías, hoteles o redes con dispositivos de terceros) también asignan direcciones privadas RFC 1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`). Al conectarse a una red no confiable, aplicar el patrón combinado:
> - `vpn-ctl on`: cifra el 100% del tráfico hacia Internet y las consultas DNS por WireGuard (`wg0`).
> - `ssh-ctl off`: cierra el puerto `22/tcp` durante la sesión actual (deja 0 puertos expuestos a la LAN manteniendo el rescate tras reinicio). Si se va a reiniciar el equipo en esa misma red, usar `ssh-ctl disable` y reactivar con `ssh-ctl on` al volver a una red de confianza.

### 3. Procedimiento de Rescate ante Fallo Gráfico o Rotura de Pantalla

#### Escenario A: Fallo de sesión gráfica (SDDM devuelve al login)
1. Ingresar desde otra máquina en la misma LAN mediante `ssh jorge@<IP>` (o localmente por TTY con `Ctrl + Alt + F3`).
2. Inspeccionar el último crash report de Hyprland y los logs de SDDM:
   ```bash
   ls -lt ~/.cache/hyprland/ | head -n 5
   tail -n 50 "$(ls -t ~/.cache/hyprland/hyprlandCrashReport*.txt | head -n 1)"
   sudo journalctl -u sddm -b --no-pager | tail -n 50
   ```
3. Corregir la configuración en el repositorio de dotfiles, reaplicar Home Manager y validar el Flake:
   ```bash
   cd "${DOTFILES_DIR:-$HOME/dotfiles}"
   ./switch && nix flake check .
   sudo systemctl reboot
   ```

> [!IMPORTANT]
> Nunca declarar `AQ_DRM_DEVICES` con rutas `/dev/dri/by-path/pci-0000:00:02.0-card` en Hyprland: Aquamarine interpreta `:` como delimitador de lista de GPUs, fragmenta la ruta en segmentos inexistentes y aborta `CBackend::create()` impidiendo el inicio de la sesión gráfica.

#### Escenario B: Rotura física de pantalla
1. Encender la laptop conectada a la red Wi-Fi habitual o mediante cable Ethernet (las reglas `ufw limit` no están atadas a un nombre de interfaz).
2. Esperar el arranque de red y `ssh.service` (~20 segundos) y conectar desde otro equipo de la LAN:
   ```bash
   ssh jorge@<IP_DE_LA_LAPTOP>
   ```

### 4. Comandos de Verificación y Auditoría de SSH

Para comprobar la sintaxis y verificar que `Match Address` aplica la política diferenciada entre LAN y origen externo:
```bash
sudo sshd -t
sudo sshd -T -C user=jorge,host=192.168.1.50,addr=192.168.1.50 | grep -E "^(passwordauthentication|authenticationmethods|permitrootlogin|allowusers) "
sudo sshd -T -C user=jorge,host=8.8.8.8,addr=8.8.8.8 | grep -E "^(passwordauthentication|authenticationmethods|permitrootlogin|allowusers) "
sudo ufw status numbered
```

---

## Runbook 11: Virtualización Nativa KVM/QEMU + `virt-manager`

Este procedimiento documenta el despliegue y la operación del hipervisor nativo KVM/QEMU + `libvirt` + `virt-manager` gestionado por el módulo opcional de Nivel 1 [setup/modules/kvm.sh](../../setup/modules/kvm.sh).

### 1. Activación del Módulo en Cualquier Host

El módulo `kvm` es activable de forma declarativa o puntual en cualquier host con soporte de virtualización por hardware (Intel VT-x / AMD-V):

* **Declarativa (persistente por host):** declarar `ENABLE_KVM=1` en `hosts/<host>/system.conf` y ejecutar:
  ```bash
  sudo bash ./setup/instalar.sh
  ```
* **Puntual vía CLI (sin modificar `system.conf`):**
  ```bash
  # Instalar únicamente el módulo KVM sin reprovisionar el núcleo base:
  sudo bash ./setup/instalar.sh --only kvm

  # O incluir KVM durante un aprovisionamiento completo:
  sudo bash ./setup/instalar.sh --with-kvm
  ```

### 2. Arquitectura y Decisiones de Diseño

| Componente | Configuración Aplicada | Motivo Técnico |
| :--- | :--- | :--- |
| **Paquetes Nivel 1** | `qemu-kvm`, `qemu-utils`, `libvirt-daemon-system`, `libvirt-clients`, `virt-manager`, `gir1.2-spiceclientgtk-3.0`, `dnsmasq-base`, `ovmf` | Virtualización por hardware Intel VT-x / AMD-V (`/dev/kvm`), consola SPICE y firmware UEFI (`OVMF_CODE_4M.fd`). |
| **Activación bajo demanda** | `libvirtd.socket` y `virtlogd.socket` en `enabled`; `libvirtd.service` y `virtlogd.service` en `disabled` | 0 MB de RAM y 0 procesos residentes en reposo; los demonios solo arrancan al abrir `virt-manager` o invocar `virsh`. |
| **Almacenamiento (HDD)** | Pool `default` en `/home/vms` e imágenes en `/home/vms/iso` (`root:libvirt`, `chmod 2775`) | Evita saturar la partición raíz `/` en SSD y permite que `libvirt-qemu` atraviese `/home/vms` sin relajar permisos del directorio personal. |
| **Permisos de usuario** | `$CURRENT_USER` (ej. `jorge`) en grupos `kvm` y `libvirt` | Operación completa de `virt-manager` y `virsh` (`qemu:///system`) sin `sudo` tras reiniciar sesión. |
| **Red NAT `default` vs UFW** | Red `default` (`virbr0`, `192.168.122.0/24`) con `autostart`; cadenas `LIBVIRT_INP`/`LIBVIRT_FWI`/`LIBVIRT_FWO` insertadas antes de `ufw-*` | Provee DHCP, DNS y salida a internet a las VMs sin modificar `DEFAULT_FORWARD_POLICY="DROP"` en `/etc/default/ufw` ni abrir puertos en LAN/WAN. |

### 3. Flujo Operativo (Imágenes ISO, Snapshots y SSH)

1. **Guardar imágenes ISO** en `/home/vms/iso/` (por ejemplo Debian netinst, Ubuntu Server, Alpine, Arch o Kali).
2. **Abrir `virt-manager`** (crea discos `.qcow2` automáticamente en `/home/vms`).
3. **Asignación de referencia en equipos con 8 GiB de RAM (ej. `jorge-terciaria`, 7.7 GiB utilizables):**
   * 1 VM Linux servidor/CLI (Debian/Ubuntu Server/Alpine): 1–2 vCPU, 1024–2048 MB RAM, 15–20 GB disco `qcow2`.
   * 2 VMs simultáneas para laboratorios de red/firewall: 1 vCPU y 512–1024 MB RAM cada una.
4. **Snapshots instantáneos** antes de modificar firewalls, servicios o configuraciones del sistema:
   ```bash
   # Crear punto de restauración limpio
   virsh -c qemu:///system snapshot-create-as --domain <nombre-vm> --name "estado-limpio"

   # Revertir al estado limpio tras finalizar o romper el laboratorio
   virsh -c qemu:///system snapshot-revert --domain <nombre-vm> --snapshotname "estado-limpio"

   # Listar snapshots existentes
   virsh -c qemu:///system snapshot-list --domain <nombre-vm>
   ```
5. **Conexión SSH desde la terminal del host hacia la VM:**
   ```bash
   virsh -c qemu:///system domifaddr <nombre-vm>
   ssh usuario@192.168.122.<IP>
   ```

### 4. Comandos de Verificación y Auditoría

```bash
# Confirmar socket activation (0 MB en reposo)
systemctl is-enabled libvirtd.socket virtlogd.socket libvirtd.service virtlogd.service

# Verificar pool de almacenamiento en /home/vms y red NAT default
virsh -c qemu:///system pool-dumpxml default | grep -oP '(?<=<path>).*(?=</path>)'
virsh -c qemu:///system net-list --all

# Verificar membresía de grupos y permisos de /home/vms
id -Gn "$USER"
namei -l /home/vms/iso
```





