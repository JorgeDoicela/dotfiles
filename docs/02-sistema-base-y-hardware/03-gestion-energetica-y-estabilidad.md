# 02.3 — Gestión Energética, Estabilidad del Kernel e Higiene de Servicios

Este documento especifica la arquitectura de gestión energética modular (TLP), el ajuste de parámetros del kernel (`sysctl`), la provisión defensiva de memoria swap, la protección proactiva contra bloqueos por agotamiento de memoria (`earlyoom`) y las políticas de higiene de servicios `systemd` desplegadas en la Capa 1 (Debian base) mediante [../setup/instalar.sh](../../setup/instalar.sh).

---

## 1. Arquitectura Modular de Gestión Energética (TLP Drop-Ins)

La gestión de energía en laptops se estructura mediante un esquema de archivos *drop-in* en `/etc/tlp.d/`, separando las reglas universales de seguridad energética de los ajustes térmicos específicos de cada máquina.

```mermaid
flowchart TD
    Base["/etc/tlp.conf (sin parámetros activos)"] --> Drop10["/etc/tlp.d/10-base.conf (política universal de laptops)"]
    Drop10 --> CheckHost{"¿Existe 99-<hostname>.conf?"}
    CheckHost -->|Sí| Drop99["/etc/tlp.d/99-jorge-terciaria.conf (override térmico específico)"]
    CheckHost -->|No| BatteryCheck{"¿Existe /sys/class/power_supply/BAT*?"}
    Drop99 --> BatteryCheck
    BatteryCheck -->|Sí| EnableTLP["systemctl enable --now tlp.service"]
    BatteryCheck -->|No| SkipTLP["Omitir tlp.service (desktop sin batería)"]
```

### 1.1 Rol de `tlp.conf` como Archivo Base Limpio

El archivo [../setup/etc/tlp.conf](../../setup/etc/tlp.conf) se despliega en `/etc/tlp.conf` **intencionalmente sin parámetros activos** (solo comentarios descriptivos). Esta decisión cumple dos objetivos técnicos:

1. **Precedencia real de `/etc/tlp.d/*.conf`:** En TLP, las directivas definidas en `/etc/tlp.conf` tienen menor prioridad que los *drop-ins* solo si no se mezclan con valores heredados del paquete; mantener el archivo principal limpio elimina ambigüedades al auditar la configuración efectiva.
2. **Prevención de conflictos con `dpkg`:** Evita solicitudes interactivas de resolución de conflictos (`conffile`) durante actualizaciones de paquetes `tlp` y `tlp-rdw` en Debian.

### 1.2 Política Universal de Laptops (`10-base.conf`)

El archivo [../setup/etc/tlp.d/10-base.conf](../../setup/etc/tlp.d/10-base.conf) se instala en `/etc/tlp.d/10-base.conf` en todos los equipos y define un perfil base seguro para plataformas Intel y AMD.

| Subsistema | Parámetro | Valor | Propósito Técnico |
| :--- | :--- | :--- | :--- |
| **Radios al arranque** | `RESTORE_DEVICE_STATE_ON_STARTUP` | `0` | Impide restaurar el estado previo de radios al reiniciar. |
| **Radios al arranque** | `DEVICES_TO_DISABLE_ON_STARTUP` | `"bluetooth"` | Mantiene Bluetooth apagado en el inicio para reducir consumo en reposo. |
| **CPU (AC / BAT)** | `CPU_SCALING_GOVERNOR_ON_AC` / `BAT` | `powersave` / `powersave` | Delega el escalado dinámico de frecuencia al driver `intel_pstate` / `amd-pstate`. |
| **CPU (AC / BAT)** | `CPU_ENERGY_PERF_POLICY_ON_AC` / `BAT` | `balance_performance` / `balance_power` | Prioriza respuesta con cargador conectado y eficiencia en batería. |
| **CPU (AC / BAT)** | `CPU_BOOST_ON_AC` / `BAT` | `1` / `0` | Habilita Turbo Boost en AC y lo deshabilita en batería. |
| **CPU (AC / BAT)** | `CPU_HWP_DYN_BOOST_ON_AC` / `BAT` | `1` / `0` | Activa HWP Dynamic Boost únicamente con alimentación AC. |
| **CPU (AC / BAT)** | `CPU_MIN_PERF_ON_AC` / `BAT` | `0` / `0` | Permite reducir al estado P mínimo en inactividad. |
| **CPU (AC / BAT)** | `CPU_MAX_PERF_ON_AC` / `BAT` | `100` / `60` | Permite 100% de rendimiento en AC y limita al 60% en batería. |
| **SATA / AHCI** | `SATA_LINKPWR_ON_AC` / `BAT` | `med_power_with_dipm` | Equilibrio seguro de ahorro en enlaces SATA sin riesgo de corrupción. |
| **SATA / AHCI** | `AHCI_RUNTIME_PM_ON_AC` / `BAT` | `on` / `auto` | Controlador AHCI siempre activo en AC; suspensión dinámica en batería. |
| **SATA / AHCI** | `AHCI_RUNTIME_PM_TIMEOUT` | `15` | Tiempo de inactividad (segundos) antes de suspender puertos AHCI en batería. |
| **PCIe / Runtime PM** | `PCIE_ASPM_ON_AC` / `BAT` | `default` / `default` | Respeta las políticas ASPM declaradas por el firmware BIOS/UEFI. |
| **PCIe / Runtime PM** | `RUNTIME_PM_ON_AC` / `BAT` | `on` / `auto` | Desactiva Runtime PM agresivo en AC y lo habilita en batería. |
| **PCIe / Runtime PM** | `RUNTIME_PM_DRIVER_DENYLIST` | `"mei_me nouveau radeon xhci_hcd ath10k_pci"` | Excluye controladores sensibles (Wi-Fi QCA9377, Radeon, xHCI, MEI) para evitar congelamientos o pérdidas de enlace. |
| **Red y Wi-Fi** | `WIFI_PWR_ON_AC` / `BAT` | `off` / `off` | Desactiva el ahorro energético de Wi-Fi para evitar latencia elevada y microcortes. |
| **Red y Wi-Fi** | `WOL_DISABLE` | `Y` | Deshabilita Wake-on-LAN para eliminar consumo residual en estado apagado. |
| **Audio** | `SOUND_POWER_SAVE_ON_AC` / `BAT` | `1` / `1` | Activa ahorro de energía del códec de audio tras 1 segundo de inactividad. |
| **Audio** | `SOUND_POWER_SAVE_CONTROLLER` | `Y` | Permite suspender el controlador de audio cuando no hay flujos activos. |
| **USB** | `USB_AUTOSUSPEND` | `1` | Habilita autosuspensión de dispositivos USB inactivos. |
| **USB** | `USB_EXCLUDE_AUDIO` / `BTUSB` / `PRINTER` | `1` / `1` / `1` | Excluye interfaces de audio USB, dongles Bluetooth e impresoras de la autosuspensión. |
| **USB** | `USB_EXCLUDE_PHONE` | `0` | Permite gestión de energía estándar en teléfonos conectados por USB. |
| **Suspensión y Batería** | `MEM_SLEEP_ON_AC` / `BAT` | `s2idle` / `deep` | Usa `s2idle` conectado a corriente y suspensión profunda S3 (`deep`) en batería. |
| **Suspensión y Batería** | `START_CHARGE_THRESH_BAT0` / `STOP_CHARGE_THRESH_BAT0` | `75` / `80` | Mantiene la carga entre 75% y 80% para prolongar el ciclo de vida de la celda (cuando el firmware lo soporta). |
| **Suspensión y Batería** | `RESTORE_THRESHOLDS_ON_BAT` | `1` | Restaura los umbrales configurados al desconectar el cargador. |
| **Kernel** | `NMI_WATCHDOG` | `0` | Deshabilita el watchdog NMI para evitar interrupciones periódicas innecesarias. |

### 1.3 Perfil Térmico Silencioso de `jorge-terciaria` (`99-jorge-terciaria.conf`)

El archivo [../setup/etc/tlp.d/99-jorge-terciaria.conf](../../setup/etc/tlp.d/99-jorge-terciaria.conf) sobreescribe la política base en la laptop Dell Inspiron 5570 (`Intel Core i7-8550U`, `Intel UHD 620` + `AMD Radeon R7 M360`, SSD `/` y HDD `/home`) para priorizar bajas temperaturas y operación silenciosa del ventilador (0 RPM en cargas de lectura, estudio y multimedia).

| Subsistema | Parámetro | Valor | Justificación de Ingeniería |
| :--- | :--- | :--- | :--- |
| **CPU** | `CPU_DRIVER_OPMODE_ON_AC` / `BAT` | `active` / `active` | Mantiene `intel_pstate` en modo activo con gestión HWP por hardware. |
| **CPU** | `CPU_ENERGY_PERF_POLICY_ON_AC` / `BAT` | `balance_power` / `balance_power` | Evita escalados agresivos de voltaje incluso conectado a AC. |
| **CPU** | `CPU_BOOST_ON_AC` / `BAT` | `0` / `0` | Suprime Turbo Boost en ambos modos para eliminar picos térmicos y activación abrupta del ventilador. |
| **CPU** | `CPU_HWP_DYN_BOOST_ON_AC` / `BAT` | `0` / `0` | Desactiva ráfagas dinámicas HWP en AC y BAT. |
| **CPU** | `CPU_MAX_PERF_ON_AC` / `BAT` | `70` / `55` | Acota el techo de rendimiento al 70% en AC y 55% en batería. |
| **iGPU Intel UHD 620** | `INTEL_GPU_MIN_FREQ_ON_AC` / `BAT` | `300` / `300` | Frecuencia base mínima de reposo (300 MHz). |
| **iGPU Intel UHD 620** | `INTEL_GPU_MAX_FREQ_ON_AC` / `BOOST_FREQ_ON_AC` | `850` / `850` | Recorta la cola superior ineficiente (hasta 1150 MHz) a 850 MHz en AC. |
| **iGPU Intel UHD 620** | `INTEL_GPU_MAX_FREQ_ON_BAT` / `BOOST_FREQ_ON_BAT` | `600` / `600` | Limita la iGPU a 600 MHz en batería para reducir disipación en el encapsulado compartido CPU/iGPU. |
| **dGPU AMD Radeon R7 M360** | `RADEON_DPM_PERF_LEVEL_ON_AC` / `BAT` | `low` / `low` | Fija el nivel DPM en estado bajo. |
| **dGPU AMD Radeon R7 M360** | `RADEON_DPM_STATE_ON_AC` / `BAT` | `battery` / `battery` | Mantiene el perfil DPM de menor consumo en la GPU dedicada. |
| **PCIe y AHCI** | `RUNTIME_PM_ON_AC` | `auto` | Extiende el Runtime PM a dispositivos PCIe no excluidos incluso en AC. |
| **PCIe y AHCI** | `AHCI_RUNTIME_PM_ON_AC` / `BAT` | `on` / `on` | Sobreescribe el `auto` de `10-base.conf` en batería para mantener los puertos AHCI activos y evitar pausas de 3–5 segundos al despertar `sda`/`sdb`. |
| **Discos por ID persistente** | `DISK_DEVICES` | `"ata-SSSTC_CVB-8D128-HP_UKCVC01ZTE91BK ata-TOSHIBA_MQ01ABD100_Z6T5S9JOS"` | Identifica SSD (`/`) y HDD (`/home`) por `/dev/disk/by-id` para inmunidad frente a cambios de enumeración `sda`/`sdb`. |
| **Discos por ID persistente** | `DISK_APM_LEVEL_ON_AC` / `BAT` | `"254 254"` / `"254 192"` | Desactiva APM agresivo en el SSD (`254`); en el HDD mantiene `254` en AC y `192` en batería para evitar aparcamientos excesivos de cabezales. |
| **Discos por ID persistente** | `DISK_IOSCHED` | `"mq-deadline mq-deadline"` | Fija el planificador de E/S `mq-deadline` en ambas unidades para latencia predecible. |
| **Discos por ID persistente** | `DISK_SPINDOWN_TIMEOUT_ON_AC` / `BAT` | `"0 0"` / `"0 0"` | Deshabilita el apagado agresivo del motor del HDD (`/home`) para evitar latencias de reactivación y desgaste mecánico. |

### 1.4 Despliegue y Activación Condicional en `setup/instalar.sh`

El orquestador [../setup/instalar.sh](../../setup/instalar.sh) ejecuta la instalación y activación de TLP de forma condicional:

1. Copia siempre `tlp.conf` y `tlp.d/10-base.conf`.
2. Copia `tlp.d/99-${CURRENT_HOST}.conf` únicamente si el archivo existe para el host objetivo.
3. Habilita y arranca `tlp.service` únicamente cuando el sistema expone al menos una batería en `sysfs`:
   ```bash
   if compgen -G "/sys/class/power_supply/BAT*" >/dev/null 2>&1; then
       systemctl enable --now tlp.service 2>/dev/null || true
   fi
   ```
   En estaciones de escritorio sin batería, el servicio permanece inactivo para evitar políticas orientadas a portátiles.

---

## 2. Parámetros de Kernel (`sysctl`) y Memoria Virtual

### 2.1 Optimización de Kernel (`99-sysctl-optimization.conf`)

El archivo [../setup/etc/sysctl-optimization.conf](../../setup/etc/sysctl-optimization.conf) se despliega en `/etc/sysctl.d/99-sysctl-optimization.conf`. Antes de copiarlo, `setup/instalar.sh` ejecuta `rm -f /etc/sysctl.d/99-sysctl.conf` para eliminar el enlace heredado que pudiera sobreescribir o duplicar parámetros en Debian, y posteriormente aplica la configuración en caliente mediante `sysctl --system`.

| Parámetro | Valor | Efecto en el Kernel |
| :--- | :---: | :--- |
| `vm.swappiness` | `10` | Reduce la propensión del kernel a desplazar páginas anónimas de RAM hacia swap (valor por defecto en Linux: `60`), previniendo *swap thrashing* en cargas de escritorio. |
| `vm.vfs_cache_pressure` | `50` | Reduce la agresividad con la que el kernel reclama cachés de `dentries` e `inodes` (valor por defecto: `100`), acelerando recorridos frecuentes del árbol de archivos y operaciones Git/Nix. |
| `kernel.nmi_watchdog` | `0` | Desactiva el detector de bloqueos basado en NMI para ahorrar ciclos de CPU y evitar interrupciones espurias durante el apagado o suspensión. |

### 2.2 Provisión Defensiva de Swap (`/home/swapfile`)

Para absorber picos transitorios de memoria en equipos con RAM limitada sin recurrir a una partición fija, [../setup/instalar.sh](../../setup/instalar.sh) aprovisiona un archivo swap de 8 GB bajo condiciones estrictas de seguridad:

1. **Verificación de swap existente:** Ejecuta `swapon --show --noheadings`. Si ya existe cualquier partición o archivo swap activo, omite el bloque completo.
2. **Verificación de espacio libre:** Comprueba con `df -Pk /home` que `/home` disponga de más de 12 GB libres (`> 12582912` KB) antes de reservar los 8 GB.
3. **Creación y permisos:** Crea `/home/swapfile` mediante `fallocate -l 8G /home/swapfile` (con respaldo automático a `dd if=/dev/zero ... bs=1M count=8192` si el sistema de archivos no soporta `fallocate`), aplica `chmod 600` y formatea con `mkswap`.
4. **Activación y persistencia segura:** Ejecuta `swapon /home/swapfile`. Solo si la activación tiene éxito, añade la entrada `/home/swapfile none swap sw 0 0` a `/etc/fstab` de forma idempotente; si el sistema de archivos es incompatible, registra un aviso y no altera `/etc/fstab`.

---

## 3. Defensa Activa Anti-Freeze (`earlyoom`)

Cuando la RAM física y la swap se agotan simultáneamente, el OOM Killer nativo del kernel suele actuar demasiado tarde, provocando congelamientos severos de la interfaz por *thrashing* de disco. Para evitarlo, el sistema despliega `earlyoom` habilitado mediante `systemctl enable --now earlyoom` y configurado en [../setup/etc/default/earlyoom](../../setup/etc/default/earlyoom) (`/etc/default/earlyoom`).

```mermaid
flowchart LR
    Monitor["earlyoom (monitoreo continuo)"] --> Threshold{"¿RAM libre < 5% y Swap libre < 10%?"}
    Threshold -->|No| Report["Reporte periódico en syslog cada 60s (-r 60)"]
    Threshold -->|Sí| Filter["Evaluar lista de procesos"]
    Filter --> Avoid["Proteger --avoid (Hyprland, sddm, systemd, pipewire, sshd...)"]
    Filter --> Prefer["Priorizar --prefer (navegadores y suites ofimáticas)"]
    Prefer --> Terminate["Enviar SIGTERM -> SIGKILL selectivo"]
```

### 3.1 Desglose de Banderas de `EARLYOOM_ARGS`

| Bandera | Valor | Comportamiento |
| :--- | :--- | :--- |
| `-m 5` | 5% RAM | Activa intervención (`SIGTERM`, y `SIGKILL` al alcanzar la mitad del umbral) si la memoria RAM disponible cae por debajo del 5%. |
| `-s 10` | 10% Swap | Condición combinada de swap disponible por debajo del 10% antes de terminar procesos. |
| `-r 60` | 60 s | Registra el estado de memoria en el diario del sistema cada 60 segundos para trazabilidad. |
| `--syslog` | Activo | Envía los reportes y eventos de terminación directamente a `syslog`/`systemd-journald`. |
| `--prefer` | `^(QtWebEngineProcess\|chrome\|brave\|firefox\|DesktopEditors\|editors_helper)$` | Incrementa la puntuación de terminación para procesos de navegadores web y editores ofimáticos (ONLYOFFICE) susceptibles a fugas de memoria. |
| `--avoid` | `^(Hyprland\|sddm\|systemd\|dbus-daemon\|pipewire\|wireplumber\|waybar\|alacritty\|sshd\|bash)$` | Protege el compositor Wayland, gestor de sesiones, bus del sistema, pila de audio, barra, terminal, acceso remoto SSH y shell interactivo. |

---

## 4. Higiene de Servicios Systemd, Arranque Silencioso y Mantenimiento de Almacenamiento

### 4.1 Arranque Silencioso (`system.conf` y `fsck-silent.conf`)

Para eliminar ruido de consola durante el inicio manteniendo visibilidad inmediata de errores reales:

* **Gestor `systemd`** ([../setup/etc/system.conf](../../setup/etc/system.conf) desplegado en `/etc/systemd/system.conf`):
  * `LogLevel=err`: Limita el registro en consola a errores críticos.
  * `ShowStatus=error`: Suprime las líneas `[ OK ]` de arranque normal y muestra estado únicamente si alguna unidad falla.
* **Verificación de sistemas de archivos (`fsck`)** ([../setup/etc/fsck-silent.conf](../../setup/etc/fsck-silent.conf) desplegado como *drop-in* en `/etc/systemd/system/systemd-fsck@.service.d/silent.conf` y `/etc/systemd/system/systemd-fsck-root.service.d/silent.conf`):
  * `StandardOutput=null`: Oculta mensajes informativos `clean, X/Y files, Z/W blocks`.
  * `StandardError=journal+console`: Conserva la salida de errores tanto en `journald` como en la consola física en caso de inconsistencia de disco.

### 4.2 Timeout de Retroiluminación de Teclado Dell

El archivo [../setup/etc/dell-kbd-backlight-timeout.service](../../setup/etc/dell-kbd-backlight-timeout.service) define un servicio `oneshot` persistente (`RemainAfterExit=yes`, `WantedBy=multi-user.target`) que ejecuta:

```sh
/usr/bin/sh -c 'echo 5m > /sys/class/leds/dell::kbd_backlight/stop_timeout'
```

Su activación está protegida por dos capas de seguridad:

1. **En tiempo de aprovisionamiento (`setup/instalar.sh`):** Solo se copia y habilita si `/sys/class/dmi/id/sys_vendor` coincide con la expresión `^(Dell.*|DELL.*)`.
2. **En tiempo de ejecución (`systemd`):** Declara `ConditionPathExists=/sys/class/leds/dell::kbd_backlight/stop_timeout` y ordena su inicio tras `local-fs.target` y `systemd-udev-settle.service`, evitando fallos en modelos Dell sin teclado retroiluminado.

### 4.3 Política de Socket Activation Bajo Demanda

Los demonios pesados que no requieren ejecución continua se configuran en modo *socket activation* para mantener un consumo de **0 MB de RAM en reposo** y arrancar automáticamente ante la primera conexión de cliente.

| Subsistema | Origen de Despliegue | Unidades Habilitadas (Socket) | Unidades Deshabilitadas (Service) |
| :--- | :--- | :--- | :--- |
| **Contenedores (Docker)** | [../setup/modules/docker.sh](../../setup/modules/docker.sh) | `docker.socket` | `docker.service`, `containerd.service` |
| **Virtualización (KVM/Libvirt)** | [../setup/modules/kvm.sh](../../setup/modules/kvm.sh) | `libvirtd.socket`, `virtlogd.socket` | `libvirtd.service`, `virtlogd.service` |
| **Impresión (CUPS)** | [../setup/instalar.sh](../../setup/instalar.sh) | `cups.socket` | `cups.service`, `cups-browsed.service` |

### 4.4 Mantenimiento de SSD y Enmascaramiento de Timers sin Uso

En [../setup/instalar.sh](../../setup/instalar.sh) se aplica una política explícita de temporizadores:

* **Habilitado y activo:** `fstrim.timer` para ejecución periódica de `TRIM` en unidades SSD, preservando el rendimiento de escritura y la longevidad de las celdas NAND.
* **Deshabilitados y enmascarados (`systemctl mask`):**
  * `xfs_scrub_all.timer` (sin volúmenes XFS en el esquema de particiones).
  * `mdcheck_start.timer`, `mdcheck_continue.timer`, `mdmonitor-oneshot.timer` (sin arreglos RAID por software `mdadm`).

El enmascaramiento impide que actualizaciones de paquetes o dependencias indirectas reactiven estos temporizadores.

### 4.5 Higiene de GVFS y Bluetooth

* **Prevención de automontaje de red en GVFS:** En sistemas de archivos de red sin servidores locales activos, los módulos `network` y `wsdd` de GVFS pueden introducir demoras en el gestor de archivos (`PCManFM-Qt`). Para deshabilitar `AutoMount=true` sin que `apt` revierta el cambio al actualizar `gvfs-backends`, `setup/instalar.sh` registra un desvío oficial con `dpkg-divert`:
  * `/usr/share/gvfs/mounts/network.mount` -> desviado a `network.mount.distrib` y parcheado con `AutoMount=false`.
  * `/usr/share/gvfs/mounts/wsdd.mount` -> desviado a `wsdd.mount.distrib` y parcheado con `AutoMount=false`.
* **Controlador Bluetooth en reposo:** Además de la directiva de TLP, `setup/instalar.sh` establece `AutoEnable=false` en `/etc/bluetooth/main.conf` para impedir que `bluetoothd` encienda el adaptador automáticamente al iniciar el sistema o tras reanudar desde suspensión.

---

## 5. Comandos de Diagnóstico y Verificación

Los siguientes comandos permiten auditar en tiempo real el estado efectivo de cada subsistema:

```bash
# 1. Estado general de TLP, perfiles activos, CPU, gráficos y discos
sudo tlp-stat -s
sudo tlp-stat -p
sudo tlp-stat -g
sudo tlp-stat -d

# 2. Parámetros de memoria virtual y watchdog NMI en el kernel activo
sysctl vm.swappiness vm.vfs_cache_pressure kernel.nmi_watchdog

# 3. Estado y registro reciente de earlyoom
systemctl status earlyoom --no-pager
journalctl -u earlyoom -n 20 --no-pager

# 4. Verificación de swap activa
swapon --show

# 5. Unidades enmascaradas, timers de almacenamiento y sockets bajo demanda
systemctl list-unit-files --state=masked
systemctl status fstrim.timer --no-pager
systemctl status docker.socket libvirtd.socket virtlogd.socket cups.socket --no-pager

# 6. Verificación de desvíos dpkg-divert de GVFS y timeout de teclado Dell
dpkg-divert --list '/usr/share/gvfs/mounts/*'
systemctl status dell-kbd-backlight-timeout.service --no-pager
```

---

## Navegación

* [Volver al Catálogo Maestro de Documentación](../00-indice-general.md)
