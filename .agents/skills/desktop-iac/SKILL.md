---
name: desktop-iac
description: Guía operativa y flujos de trabajo para administrar este entorno Desktop IaC (Nix Flakes, Home Manager Standalone, perfiles de laptops y módulos). Activa esta skill al modificar configuraciones, agregar hosts o auditar consistencia en dotfiles-nix.
---

# Habilidad Técnica: Operación de Desktop IaC (dotfiles-nix)

Esta skill proporciona las directrices y flujos de trabajo para modificar, depurar y expandir el sistema de gestión declarativa de las laptops de trabajo.

---

## 1. Principio Fundamental: Causa Raíz y Soluciones Profesionales

Ante cualquier fallo reportado en las laptops:
1. **Identificar la Causa Raíz:** No reiniciar servicios en bucle ni forzar sobreescrituras en caliente. Diagnosticar con `journalctl --user`, `hyprctl`, o logs de aplicación.
2. **Cero Parches Silenciosos:** No ocultar advertencias ni parchar temporalmente archivos en `~/.config/`. La corrección debe originarse en la expresión Nix o plantilla de `raw_configs/`.
3. **Idempotencia:** Cualquier cambio en scripts o módulos debe poder aplicarse decenas de veces sin efectos secundarios destructivos.

---

## 2. Flujo de Trabajo para Modificar Módulos

Al realizar cambios en `modules/`:

1. **Localizar la Responsabilidad:**
   * Apariencia, tipografía, cursor, GTK/Qt: [modules/style.nix](../../../modules/style.nix).
   * Servicios de usuario systemd, compositor, barras, OSD: [modules/desktop.nix](../../../modules/desktop.nix).
   * Aplicaciones de usuario, terminal Alacritty, flags de navegador: [modules/apps.nix](../../../modules/apps.nix).
   * Shell Zsh, Git, prompts, FZF: [modules/shell.nix](../../../modules/shell.nix).
   * Scripts de usuario en `~/.local/bin/`: [modules/scripts.nix](../../../modules/scripts.nix).

2. **Validar la Sintaxis del Flake:**
   Siempre antes de aplicar o commitear desde la raíz del repositorio:
   ```bash
   nix flake check .
   ```

3. **Probar el Despliegue Local:**
   ```bash
   ./switch
   ```

---

## 3. Flujo de Trabajo para Nuevas Laptops o Perfiles

Para agregar o modificar un host:

1. **Crear directorio en `hosts/<nombre-host>/`:**
   * `default.nix`: Define los parámetros tipográficos, de rendimiento y de escala en `mySystem` (incluyendo `waybarConfig` si requiere múltiples barras), y los enlaces específicos de monitores.
   * `monitors.conf`: Configuración exacta de resolución, tasa de refresco, offsets y `addreserved` si aplica (opcional: `modules/desktop.nix` provee un fallback nativo a escala `1.0`).
   * `system.conf`: Manifiesto declarativo de módulos opcionales Nivel 1 (`ENABLE_STEAM`, `ENABLE_WINE`, `ENABLE_KVM`, `ENABLE_DOCKER`, `ENABLE_DOTNET`, `ENABLE_PSEINT`, `ENABLE_ANTIGRAVITY`; si se omite, todos inician en `0` para equipos de pocos recursos).

2. **Auto-descubrimiento en `flake.nix`:**
   `flake.nix` descubre dinámicamente cualquier subdirectorio en `hosts/` con `default.nix` (`builtins.readDir ./hosts`), sin editar el Flake manualmente. Solo añade los archivos al índice de Git (`git add hosts/<nombre-host>`).

3. **Verificar Consistencia Multi-Host y Plan Nivel 1:**
   Ejecutar `nix flake check .` y `bash ./setup/instalar.sh --host <nombre-host> --dry-run` para validar la evaluación de todos los hosts y el plan de módulos antes de aplicar.

---

## 4. Checklist de Preguntas Previas (Nueva Máquina o Nuevo Usuario)

Antes de crear un nuevo perfil en `hosts/` o adaptar el repositorio para otra persona, el agente **debe confirmar** con el usuario los siguientes puntos (sin asumir valores por defecto de hardware ni rol):

1. **Propietario:** ¿Es un nuevo equipo dentro del inventario de Jorge (mantener `user.nix`) o una adaptación para un usuario nuevo (actualizar `user.nix`: `username`, `homeDirectory`, `defaultHost`, Git y `kbLayout`)?
2. **Hostname y rol:** Nombre de red del equipo (ej. `jorge-cuarta`) y uso principal (oficina/ligera, desarrollo, gaming, virtualización).
3. **Hardware y pantallas:** Resolución nativa (768p, 1080p, 1440p), cantidad de monitores y conectores (`hyprctl monitors`), laptop (batería/TLP) o escritorio, GPU (Intel, AMD, híbrida) y posibles quirks físicos (ej. márgenes `addreserved`).
4. **Perfil de rendimiento (`mySystem.performanceProfile`):** `low` (Matte Solid sin blur/animaciones), `balanced` o `full`.
5. **Módulos opcionales de Nivel 1 (`hosts/<host>/system.conf`):** Confirmar explícitamente cuáles activar (`1`) u omitir (`0`) entre `steam`, `wine`, `kvm`, `docker`, `dotnet`, `pseint`, `antigravity` y `netsec`.
