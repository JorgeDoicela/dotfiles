{ config, pkgs, lib, ... }:

{
  options.mySystem = {
    fontSize = lib.mkOption {
      type = lib.types.number;
      default = 11;
      description = "Tamaño base de tipografía del sistema (GTK, Qt, Terminal, DConf)";
    };
    performanceProfile = lib.mkOption {
      type = lib.types.enum [ "low" "balanced" "full" ];
      default = "full";
      description = "Perfil de rendimiento visual de Hyprland (low: Pentium 4GB, balanced: Ryzen 3 8GB, full: Ryzen 7 16GB)";
    };
    cursorTheme = lib.mkOption {
      type = lib.types.str;
      default = "macOS";
      description = "Nombre del tema de cursor del ratón (XCursor / Hyprcursor)";
    };
    cursorPackage = lib.mkOption {
      type = lib.types.package;
      default = pkgs.apple-cursor;
      description = "Paquete Nix que provee el tema de cursor especificado en cursorTheme";
    };
    cursorSize = lib.mkOption {
      type = lib.types.int;
      default = 24;
      description = "Tamaño del cursor del ratón (XCursor / Hyprcursor)";
    };
    waybarFontSize = lib.mkOption {
      type = lib.types.str;
      default = "13px";
      description = "Tamaño tipográfico para Waybar";
    };
    rofiFontSize = lib.mkOption {
      type = lib.types.str;
      default = "10";
      description = "Tamaño de fuente para el lanzador Rofi";
    };
    rofiWidth = lib.mkOption {
      type = lib.types.str;
      default = "600px";
      description = "Ancho de la ventana de Rofi";
    };
    rofiHeight = lib.mkOption {
      type = lib.types.str;
      default = "350px";
      description = "Altura de la ventana de Rofi";
    };
    browserScale = lib.mkOption {
      type = lib.types.str;
      default = "1";
      description = "Factor de escala para navegadores basados en Chromium/Brave";
    };
    extraBrowserFlags = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Flags adicionales específicos de hardware para navegadores Chromium/Brave";
    };
    hyprHostEnv = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Variables de entorno específicas de hardware (formato VAR,VALOR) cargadas al inicio de Hyprland";
    };
    cursorSensitivity = lib.mkOption {
      type = lib.types.str;
      default = "0.2";
      description = "Sensibilidad del cursor en Hyprland (-1.0 a 1.0)";
    };
    scrollFactor = lib.mkOption {
      type = lib.types.str;
      default = "0.75";
      description = "Factor de desplazamiento vertical (scroll arriba/abajo) en Hyprland";
    };
    hyprActiveBorder = lib.mkOption {
      type = lib.types.str;
      default = "rgba(ffffffff)";
      description = "Color o gradiente del borde de ventana activa en Hyprland";
    };
    hyprBorderSize = lib.mkOption {
      type = lib.types.int;
      default = 1;
      description = "Grosor en píxeles del borde de ventanas en Hyprland";
    };
    hyprRounding = lib.mkOption {
      type = lib.types.int;
      default = 14;
      description = "Radio de curvatura de esquinas de ventanas en Hyprland";
    };
    swayncWidth = lib.mkOption {
      type = lib.types.int;
      default = 380;
      description = "Ancho del Centro de Control de SwayNC en píxeles";
    };
    swayncHeight = lib.mkOption {
      type = lib.types.int;
      default = 860;
      description = "Altura del Centro de Control de SwayNC en píxeles";
    };
    swayncNotificationWidth = lib.mkOption {
      type = lib.types.int;
      default = 350;
      description = "Ancho de la ventana emergente de notificación de SwayNC en píxeles";
    };
    swayncIconSize = lib.mkOption {
      type = lib.types.int;
      default = 64;
      description = "Tamaño de iconos de notificación en SwayNC";
    };
    swayncTitleSize = lib.mkOption {
      type = lib.types.str;
      default = "16px";
      description = "Tamaño tipográfico del título del Centro de Control de SwayNC";
    };
    swayncSummarySize = lib.mkOption {
      type = lib.types.str;
      default = "14px";
      description = "Tamaño tipográfico del resumen de notificación en SwayNC";
    };
    swayncBodySize = lib.mkOption {
      type = lib.types.str;
      default = "13px";
      description = "Tamaño tipográfico del cuerpo de notificación en SwayNC";
    };
    swayosdFontSize = lib.mkOption {
      type = lib.types.str;
      default = "13px";
      description = "Tamaño tipográfico de SwayOSD";
    };
    swayosdPadding = lib.mkOption {
      type = lib.types.str;
      default = "6px 14px";
      description = "Padding de la píldora de SwayOSD";
    };
    hyprshellFontSize = lib.mkOption {
      type = lib.types.str;
      default = "13px";
      description = "Tamaño tipográfico de Hyprshell";
    };
    backlightDevice = lib.mkOption {
      type = lib.types.str;
      default = "intel_backlight";
      description = "Dispositivo en /sys/class/backlight/ usado por el widget de brillo de SwayNC";
    };
    rofiLauncherPadding = lib.mkOption {
      type = lib.types.str;
      default = "60px 120px 40px 120px";
      description = "Padding para el lanzador fullscreen launcher.rasi (top right bottom left)";
    };
    rofiLauncherColumns = lib.mkOption {
      type = lib.types.int;
      default = 6;
      description = "Columnas para el lanzador fullscreen launcher.rasi";
    };
    rofiLauncherLines = lib.mkOption {
      type = lib.types.int;
      default = 4;
      description = "Filas para el lanzador fullscreen launcher.rasi";
    };
    rofiLauncherIconSize = lib.mkOption {
      type = lib.types.str;
      default = "64px";
      description = "Tamaño de iconos para el lanzador fullscreen launcher.rasi";
    };
    rofiBooksPadding = lib.mkOption {
      type = lib.types.str;
      default = "40px 80px 30px 80px";
      description = "Padding para el selector fullscreen books.rasi (top right bottom left)";
    };
    rofiBooksLines = lib.mkOption {
      type = lib.types.int;
      default = 10;
      description = "Número de líneas/filas para books.rasi";
    };
    waybarConfig = lib.mkOption {
      type = lib.types.listOf lib.types.attrs;
      default = [
        {
          include = [ "~/.config/waybar/modules.json" ];
          output = [ "eDP-1" ];
          layer = "top";
          position = "top";
          height = 26;
          spacing = 4;
          margin-top = 0;
          margin-left = 0;
          margin-right = 0;
          modules-left = [
            "custom/launcher"
            "hyprland/workspaces"
            "hyprland/window"
          ];
          modules-center = [
            "clock"
          ];
          modules-right = [
            "mpris"
            "custom/vpn"
            "network"
            "bluetooth"
            "custom/notification"
            "pulseaudio"
            "battery"
            "custom/session"
          ];
          "hyprland/workspaces" = {
            all-outputs = false;
          };
        }
      ];
      description = "Configuración declarativa de barras de Waybar para el host";
    };
  };

  config = {
    # Paquete del tema de cursor declarado para el sistema
    home.packages = [ config.mySystem.cursorPackage ];

    # Variables de entorno para tema y tamaño de cursor en Wayland / XWayland
    home.sessionVariables = {
      XCURSOR_THEME = config.mySystem.cursorTheme;
      XCURSOR_SIZE = "${toString config.mySystem.cursorSize}";
      HYPRCURSOR_THEME = config.mySystem.cursorTheme;
      HYPRCURSOR_SIZE = "${toString config.mySystem.cursorSize}";
    };

    # Configuración Declarativa de GTK con tema oficial macOS WhiteSur
    gtk = {
      enable = true;
      theme = {
        name = "WhiteSur-Dark";
        package = pkgs.whitesur-gtk-theme;
      };
      iconTheme = {
        name = "Tela-circle-dark";
        package = pkgs.tela-circle-icon-theme;
      };
      cursorTheme = {
        name = config.mySystem.cursorTheme;
        package = config.mySystem.cursorPackage;
        size = config.mySystem.cursorSize;
      };
      font = {
        name = "JetBrainsMono Nerd Font";
        size = config.mySystem.fontSize;
      };
      # Estándar moderno GTK4 / Libadwaita: delegar tema oscuro a dconf (color-scheme = "prefer-dark")
      gtk4.theme = null;
      gtk3.bookmarks = [
        "file://${config.home.homeDirectory}/Documentos Documentos"
        "file://${config.home.homeDirectory}/Descargas Descargas"
        "file://${config.home.homeDirectory}/Im%C3%A1genes Imágenes"
        "file://${config.home.homeDirectory}/V%C3%ADdeos Vídeos"
        "file://${config.home.homeDirectory}/Drive Drive"
      ];
      gtk3.extraConfig = {
        gtk-application-prefer-dark-theme = 1;
      };
    };

    # Forzar sobreescritura limpia del archivo de marcadores GTK gestionado por Home Manager
    xdg.configFile."gtk-3.0/bookmarks".force = true;

    # Enlaces simbólicos directos en ~/.local/share y ~/.themes / ~/.icons para compatibilidad universal en Debian
    home.file.".local/share/themes/WhiteSur-Dark".source = "${pkgs.whitesur-gtk-theme}/share/themes/WhiteSur-Dark";
    home.file.".themes/WhiteSur-Dark".source = "${pkgs.whitesur-gtk-theme}/share/themes/WhiteSur-Dark";

    home.file.".local/share/icons/Tela-circle-dark".source = "${pkgs.tela-circle-icon-theme}/share/icons/Tela-circle-dark";
    home.file.".icons/Tela-circle-dark".source = "${pkgs.tela-circle-icon-theme}/share/icons/Tela-circle-dark";

    home.file.".local/share/icons/${config.mySystem.cursorTheme}".source = "${config.mySystem.cursorPackage}/share/icons/${config.mySystem.cursorTheme}";
    home.file.".icons/${config.mySystem.cursorTheme}".source = "${config.mySystem.cursorPackage}/share/icons/${config.mySystem.cursorTheme}";

    # Configuración Declarativa de Qt (Fusion nativo + Qt6CT)
    qt = {
      enable = true;
      platformTheme.name = "qtct";
      style.name = "fusion";
    };

    # Configuración global del esquema oscuro en DConf / XDG Desktop Portal
    dconf.settings = {
      "org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        gtk-theme = "WhiteSur-Dark";
        icon-theme = "Tela-circle-dark";
        cursor-theme = config.mySystem.cursorTheme;
        cursor-size = config.mySystem.cursorSize;
        document-font-name = "JetBrainsMono Nerd Font ${toString config.mySystem.fontSize}";
        monospace-font-name = "JetBrainsMono Nerd Font ${toString config.mySystem.fontSize}";
      };
    };

    # Enlace declarativo de xsettingsd.conf para compatibilidad con X11 / XWayland
    xdg.configFile."xsettingsd/xsettingsd.conf".text = ''
      Net/ThemeName "WhiteSur-Dark"
      Net/IconThemeName "Tela-circle-dark"
      Gtk/CursorThemeName "${config.mySystem.cursorTheme}"
      Gtk/CursorThemeSize ${toString config.mySystem.cursorSize}
      Gtk/FontName "JetBrainsMono Nerd Font ${toString config.mySystem.fontSize}"
      Net/EnableEventSounds 1
      EnableInputFeedbackSounds 0
      Xft/Antialias 1
      Xft/Hinting 1
      Xft/HintStyle "hintfull"
      Xft/RGBA "rgb"
    '';

    # Cursor global predeterminado para aplicaciones aisladas (XDG y ruta legacy X11/XWayland ~/.icons/default)
    home.file.".local/share/icons/default/index.theme".text = ''
      [Icon Theme]
      Inherits=${config.mySystem.cursorTheme}
    '';
    home.file.".icons/default/index.theme".text = ''
      [Icon Theme]
      Inherits=${config.mySystem.cursorTheme}
    '';

    # Configuraciones declarativas de qt5ct y qt6ct parametrizadas con la escala tipográfica del host
    xdg.configFile."qt5ct/qt5ct.conf".text =
      builtins.replaceStrings [ "@FONT_SIZE@" ] [ (toString config.mySystem.fontSize) ]
        (builtins.readFile ../raw_configs/qt5ct/qt5ct.conf);
    xdg.configFile."qt6ct/qt6ct.conf".text =
      builtins.replaceStrings [ "@FONT_SIZE@" ] [ (toString config.mySystem.fontSize) ]
        (builtins.readFile ../raw_configs/qt6ct/qt6ct.conf);

    # Aliases declarativos de Fontconfig para Nerd Fonts (Waybar, terminal y fallback uniforme)
    xdg.configFile."fontconfig/fonts.conf".text = ''
      <?xml version="1.0"?>
      <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
      <fontconfig>
          <dir>~/.nix-profile/share/fonts</dir>
          <alias binding="strong">
              <family>JetBrainsMono NF</family>
              <prefer><family>JetBrainsMono Nerd Font</family></prefer>
          </alias>
          <alias binding="strong">
              <family>JetBrainsMono NFM</family>
              <prefer><family>JetBrainsMono Nerd Font Mono</family></prefer>
          </alias>
          <alias binding="strong">
              <family>monospace</family>
              <prefer>
                  <family>JetBrainsMono Nerd Font Mono</family>
                  <family>JetBrainsMono Nerd Font</family>
              </prefer>
          </alias>
          <match target="pattern">
              <test qual="any" name="family"><string>sans-serif</string></test>
              <edit name="family" mode="append" binding="strong">
                  <string>JetBrainsMono Nerd Font</string>
              </edit>
          </match>
          <match target="pattern">
              <test qual="any" name="family"><string>serif</string></test>
              <edit name="family" mode="append" binding="strong">
                  <string>JetBrainsMono Nerd Font</string>
              </edit>
          </match>
      </fontconfig>
    '';
  };
}
