{ config, pkgs, ... }:

{
  # Parámetros declarativos de escala y perfil térmico silencioso para jorge-terciaria
  # Rol: lectura, estudio y video en cama (máxima batería, mínimas temperaturas, cero blur/sombras)
  mySystem = {
    performanceProfile = "low";
    fontSize = 11;
    cursorSize = 24;
    waybarFontSize = "13px";
    rofiFontSize = "10";
    rofiWidth = "600px";
    rofiHeight = "350px";
    browserScale = "1";
    extraBrowserFlags = [
      "--render-node-override=/dev/dri/by-path/pci-0000:00:02.0-render"
    ];
    hyprHostEnv = [
      "LIBVA_DRIVER_NAME,iHD"
      "DRI_PRIME,0"
      "VK_DRIVER_FILES,/usr/share/vulkan/icd.d/intel_icd.json"
      "MESA_VK_DEVICE_SELECT,8086:5917!"
    ];
    hyprBorderSize = 2;
    hyprActiveBorder = "rgba(ffffffc6)";
    backlightDevice = "intel_backlight";
    cursorSensitivity = "0.35"; # Ligero incremento de respuesta (+0.10) para un movimiento sutilmente más ágil
    scrollFactor = "0.27";      # Punto medio fino calibrado para el touchpad
  };

  # Aislamiento en iGPU Intel UHD 620 (0000:00:02.0 / 8086:5917)
  # Nota: No declarar AQ_DRM_DEVICES con rutas /dev/dri/by-path/* porque Aquamarine usa ':' como delimitador de dispositivos;
  # además la dGPU AMD (01:00.0) carece de salidas KMS y Aquamarine la descarta automáticamente.
  # Estas variables evitan que navegadores, VA-API o Vulkan despierten la dGPU AMD Radeon R7 M360 (D3cold).
  home.sessionVariables = {
    LIBVA_DRIVER_NAME = "iHD";
    DRI_PRIME = "0";
    VK_DRIVER_FILES = "/usr/share/vulkan/icd.d/intel_icd.json";
    MESA_VK_DEVICE_SELECT = "8086:5917!";
  };

  # Configuración declarativa de hardware específica para jorge-terciaria
  xdg.configFile."hypr/monitors.conf".source = ./monitors.conf;
}

