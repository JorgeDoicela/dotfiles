# 02.2 — Gestión y Optimización de GPU AMD e Híbrida

Este documento describe la arquitectura de control de energía para gráficos AMD Radeon implementada en [setup/amdgpu/](../../setup/amdgpu/) y el aislamiento de gráficos híbridos aplicado en `jorge-terciaria`.

---

## 1. Subsistema DRM y Control DPM de AMD

El controlador de kernel `amdgpu` expone la interfaz de administración dinámica de energía (DPM — *Dynamic Power Management*) a través de `sysfs`:

```text
/sys/class/drm/card*/device/power_dpm_force_performance_level
```

### Niveles de rendimiento utilizados
1. **`low` (Bajo Consumo / Powersave):**
   * Fija las frecuencias del motor gráfico (`sclk`) y de la memoria de video (`mclk`) a sus estados mínimos operativos.
   * **Efecto:** reduce la disipación térmica del chasis, disminuye la activación de ventiladores y extiende la autonomía en batería durante cargas ligeras (lectura, edición de texto, navegación web).
2. **`auto` (Rendimiento Dinámico / Performance):**
   * Permite al controlador escalar las frecuencias dinámicamente entre estados de reloj según la demanda de cómputo 3D/Vulkan o aceleración multimedia.

---

## 2. Scripts, Mapeo de Binarios y Automatización Nivel 1 / Nivel 2

Los scripts fuente residen en [setup/amdgpu/amdgpu-powersave](../../setup/amdgpu/amdgpu-powersave) y [setup/amdgpu/amdgpu-performance](../../setup/amdgpu/amdgpu-performance). Ambos recorren `/sys/class/drm/card*/device` para localizar dinámicamente el nodo con `power_dpm_force_performance_level`, independientemente de si la GPU se enumera como `card0` o `card1`:

```bash
for card in /sys/class/drm/card*/device; do
    if [ -f "$card/power_dpm_force_performance_level" ]; then
        echo "low" > "$card/power_dpm_force_performance_level" 2>/dev/null || true
        echo "AMD GPU configurada en bajo consumo (low)"
        exit 0
    fi
done
```

### Mapeo de binarios entre capas

Los mismos dos scripts fuente se despliegan en dos ubicaciones con roles diferenciados:

| Archivo fuente en repositorio | Destino desplegado | Capa gestora | Consumidor |
|---|---|---|---|
| [setup/amdgpu/amdgpu-powersave](../../setup/amdgpu/amdgpu-powersave) | `/usr/local/sbin/amdgpu-powersave` | Nivel 1 ([setup/instalar.sh](../../setup/instalar.sh)) | `amdgpu-powersave.service` y regla `91-amdgpu-powersave.rules` (ejecución como `root`) |
| [setup/amdgpu/amdgpu-performance](../../setup/amdgpu/amdgpu-performance) | `/usr/local/sbin/amdgpu-performance` | Nivel 1 ([setup/instalar.sh](../../setup/instalar.sh)) | Regla `91-amdgpu-powersave.rules` (ejecución como `root`) |
| [setup/amdgpu/amdgpu-powersave](../../setup/amdgpu/amdgpu-powersave) | `~/.local/bin/gpu-powersave` | Nivel 2 ([modules/scripts.nix](../../modules/scripts.nix)) | Atajo `Super + Ctrl + Alt + P` en Hyprland vía `pkexec` |
| [setup/amdgpu/amdgpu-performance](../../setup/amdgpu/amdgpu-performance) | `~/.local/bin/gpu-performance` | Nivel 2 ([modules/scripts.nix](../../modules/scripts.nix)) | Atajo `Super + Ctrl + Alt + G` en Hyprland vía `pkexec` |

### Servicio systemd, regla udev y detección condicional
* **Servicio ([amdgpu-powersave.service](../../setup/amdgpu/amdgpu-powersave.service)):** unidad `oneshot` en `multi-user.target` que invoca `/usr/local/sbin/amdgpu-powersave` al iniciar el sistema para establecer el perfil `low` por defecto.
* **Regla udev ([91-amdgpu-powersave.rules](../../setup/amdgpu/91-amdgpu-powersave.rules)):** monitoriza eventos `SUBSYSTEM=="power_supply"`. Al desconectar el cargador (`ATTR{online}=="0"`) ejecuta `/usr/local/sbin/amdgpu-powersave`; al conectarlo (`ATTR{online}=="1"`) ejecuta `/usr/local/sbin/amdgpu-performance`.
* **Detección condicional en despliegue:** [setup/instalar.sh](../../setup/instalar.sh) instala estos archivos y habilita el servicio únicamente si `lspci -nn | grep -iE "(VGA|3D|Display).*(AMD|Advanced Micro Devices)"` detecta hardware gráfico AMD. En equipos sin GPU AMD, el bloque se omite sin errores.

---

## 3. Integración con Hyprland y Atajos de Teclado

Los atajos están definidos en [raw_configs/hypr/keybindings.conf](../../raw_configs/hypr/keybindings.conf) y ejecutan los enlaces de `~/.local/bin/` con elevación `pkexec` y notificación `notify-send`:

| Atajo de teclado | Comando ejecutado | Notificación |
|---|---|---|
| `Super + Ctrl + Alt + G` | `pkexec $HOME/.local/bin/gpu-performance` | `GPU: Modo Rendimiento Activado` |
| `Super + Ctrl + Alt + P` | `pkexec $HOME/.local/bin/gpu-powersave` | `GPU: Modo Ahorro Activado` |

---

## 4. Arquitectura de Gráficos Híbridos (`jorge-terciaria`: Intel UHD 620 + AMD Radeon R7 M360)

La laptop `jorge-terciaria` (Dell Latitude 5570; ver [02-inventario-laptops.md](../01-arquitectura-e-inventario/02-inventario-laptops.md)) combina una GPU integrada Intel UHD 620 (`0000:00:02.0`, PCI ID `8086:5917`) conectada al panel interno y una GPU dedicada AMD Radeon R7 M360 (`01:00.0`) sin salidas de video KMS propias.

Para mantener la dGPU AMD suspendida en estado `D3cold` durante el uso habitual y evitar despertares innecesarios por procesos de navegador, decodificación de video o enumeración de dispositivos Vulkan, [hosts/jorge-terciaria/default.nix](../../hosts/jorge-terciaria/default.nix) aísla toda la sesión gráfica y el navegador en la iGPU Intel mediante dos mecanismos declarativos:

### 4.1 Variables de entorno de sesión y Hyprland (`home.sessionVariables` y `mySystem.hyprHostEnv`)

| Variable | Valor | Función |
|---|---|---|
| `LIBVA_DRIVER_NAME` | `iHD` | Fuerza decodificación y codificación VA-API sobre el controlador Intel media-driver (`iHD`). |
| `DRI_PRIME` | `0` | Deshabilita la descarga automática de renderizado OpenGL/Mesa hacia la dGPU. |
| `VK_DRIVER_FILES` | `/usr/share/vulkan/icd.d/intel_icd.json` | Limita el cargador Vulkan al ICD de Intel, evitando que la enumeración de dispositivos despierte la dGPU AMD. |
| `MESA_VK_DEVICE_SELECT` | `8086:5917!` | Selecciona de forma estricta la Intel UHD 620 (`8086:5917`) en la capa Mesa Vulkan Device Select. |

### 4.2 Aislamiento del navegador (`mySystem.extraBrowserFlags`)
Brave recibe el flag adicional:

```text
--render-node-override=/dev/dri/by-path/pci-0000:00:02.0-render
```

Esto fuerza al proceso GPU de Chromium/Brave a abrir directamente el nodo de renderizado de la iGPU Intel en lugar de sondear nodos adicionales en `/dev/dri/`.

### 4.3 Restricción de Aquamarine respecto a `AQ_DRM_DEVICES`
No debe declararse `AQ_DRM_DEVICES` utilizando rutas persistentes de `/dev/dri/by-path/pci-0000:00:02.0-*`. El backend DRM de Hyprland (Aquamarine) utiliza el carácter `:` como delimitador de lista de dispositivos; al contener `:` dentro del identificador PCI, la ruta se divide incorrectamente y provoca fallos al inicializar las salidas. Además, dado que la dGPU AMD (`01:00.0`) carece de salidas KMS conectadas, Aquamarine la descarta automáticamente y opera de forma exclusiva sobre la iGPU Intel sin necesidad de `AQ_DRM_DEVICES`.

---

## 5. Comandos de Diagnóstico y Verificación

```bash
# Consultar el nivel de rendimiento forzado actual en AMDGPU:
cat /sys/class/drm/card*/device/power_dpm_force_performance_level

# Consultar los estados de reloj de la GPU (sclk); el estado activo aparece marcado con *:
cat /sys/class/drm/card*/device/pp_dpm_sclk

# Verificar estado de energía PCI (D3cold) de la dGPU en sistemas híbridos:
cat /sys/bus/pci/devices/0000:01:00.0/power_state
```
