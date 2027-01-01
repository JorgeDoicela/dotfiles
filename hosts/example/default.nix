# Plantilla de ejemplo para un nuevo host (ej. laptop o PC de pocos recursos)
# Copiar este directorio como hosts/<tu-hostname>/ y ajustar los parámetros según tu hardware.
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

    # Dispositivo de brillo en /sys/class/backlight/ para SwayNC (ej. "intel_backlight", "amdgpu_bl0")
    backlightDevice = "intel_backlight";
  };

  # Enlace declarativo de monitores (opcional: si se omite aplica fallback 1.0 automático)
  xdg.configFile."hypr/monitors.conf".source = ./monitors.conf;
}
