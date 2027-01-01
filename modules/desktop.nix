{ config, pkgs, lib, userConfig, ... }:

let
  isLowPerf = config.mySystem.performanceProfile == "low";
in
{
  # Paquetes declarativos del entorno de escritorio Hyprland
  # Nota: hyprlock e hypridle se delegan al Nivel 1 (Debian .deb) para integración nativa con PAM (/etc/pam.d/hyprlock)
  home.packages = with pkgs; [
    waybar
    rofi
    swaynotificationcenter
    wlogout
    grim
    slurp
    swappy
    wl-clipboard
    wl-clip-persist
    cliphist
    brightnessctl
    playerctl
    pamixer
    pavucontrol
    libnotify
    networkmanagerapplet
    hyprshell
  ];

  # Servicio de usuario Systemd para garantizar que SwayNC siempre esté activo en DBus
  services.swaync = {
    enable = true;
    settings = builtins.fromJSON (
      builtins.replaceStrings
        [ "@SWAYNC_WIDTH@"
          "@SWAYNC_HEIGHT@"
          "@SWAYNC_NOTIFICATION_WIDTH@"
          "@SWAYNC_ICON_SIZE@"
          "@BACKLIGHT_DEVICE@"
        ]
        [ (toString config.mySystem.swayncWidth)
          (toString config.mySystem.swayncHeight)
          (toString config.mySystem.swayncNotificationWidth)
          (toString config.mySystem.swayncIconSize)
          config.mySystem.backlightDevice
        ]
        (builtins.readFile ../raw_configs/swaync/config.json)
    );
    style =
      builtins.replaceStrings
        [ "@SWAYNC_TITLE_SIZE@"
          "@SWAYNC_SUMMARY_SIZE@"
          "@SWAYNC_BODY_SIZE@"
        ]
        [ config.mySystem.swayncTitleSize
          config.mySystem.swayncSummarySize
          config.mySystem.swayncBodySize
        ]
        (builtins.readFile ../raw_configs/swaync/style.css);
  };

  # Servicio de usuario Systemd para OSD moderno de volumen y brillo
  services.swayosd = {
    enable = true;
  };

  # Servicio de usuario Systemd para filtro de luz azul nativo (transición suave y programada)
  services.wlsunset = {
    enable = true;
    sunset = "18:30";
    sunrise = "01:45";
    temperature = {
      day = 6500;
      night = 3500;
    };
    gamma = "0.9";
  };

  # Servicio de usuario Systemd para selector de ventanas Alt+Tab Hyprshell
  systemd.user.services.hyprshell = {
    Unit = {
      Description = "Hyprshell window switcher daemon";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.hyprshell}/bin/hyprshell run";
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };

  # Unidad Systemd de sesión para Hyprland (eleva graphical-session.target por dependencia respetando el estándar systemd)
  # Precarga el monitor de dispositivos de almacenamiento del SO (gvfs-udisks2-volume-monitor) en el login
  # para que clientes gráficos y diálogos de archivo bajo demanda dispongan del bus D-Bus de inmediato sin congelarse.
  systemd.user.targets.hyprland-session = {
    Unit = {
      Description = "Hyprland compositor session";
      Documentation = [ "man:systemd.special(7)" ];
      BindsTo = [ "graphical-session.target" ];
      Wants = [
        "graphical-session-pre.target"
        "gvfs-udisks2-volume-monitor.service"
      ];
      After = [ "graphical-session-pre.target" ];
    };
  };

  # Enlaces declarativos comunes de Hyprland
  xdg.configFile."hypr/hyprland.conf".source = ../raw_configs/hypr/hyprland.conf;
  # Fallback declarativo de monitores (escala nativa 1.0) para nuevos hosts sin monitors.conf propio
  xdg.configFile."hypr/monitors.conf".text = lib.mkDefault "monitor = , preferred, auto, 1\n";
  xdg.configFile."hypr/host-env.conf".text =
    ''
      # Variables de entorno declarativas del cursor (XCursor / Hyprcursor)
      env = XCURSOR_THEME,${config.mySystem.cursorTheme}
      env = XCURSOR_SIZE,${toString config.mySystem.cursorSize}
      env = HYPRCURSOR_THEME,${config.mySystem.cursorTheme}
      env = HYPRCURSOR_SIZE,${toString config.mySystem.cursorSize}
    ''
    + (
      if config.mySystem.hyprHostEnv == [ ] then
        "# Sin variables de entorno específicas de hardware para este host\n"
      else
        "# Variables de entorno específicas de hardware del host\n"
        + (lib.concatMapStringsSep "\n" (entry: "env = ${entry}") config.mySystem.hyprHostEnv)
        + "\n"
    );
  xdg.configFile."hypr/hypridle.conf".source = ../raw_configs/hypr/hypridle.conf;
  xdg.configFile."hypr/hyprlock.conf".source = ../raw_configs/hypr/hyprlock.conf;
  xdg.configFile."hypr/hyprpaper.conf".source = ../raw_configs/hypr/hyprpaper.conf;
  xdg.configFile."hypr/keybindings.conf".source = ../raw_configs/hypr/keybindings.conf;
  # Perfil de rendimiento escalonado de Hyprland (low | balanced | full) generado por host
  xdg.configFile."hypr/performance.conf".text =
    if isLowPerf then ''
      # Perfil: LOW (Modo Matte Solid: cero blur, sombras, animaciones ni transparencia)
      general {
          col.inactive_border = rgba(3a3a3cff)
      }
      decoration {
          active_opacity = 1.0
          inactive_opacity = 1.0
          blur {
              enabled = false
          }
          shadow {
              enabled = false
          }
      }
      animations {
          enabled = no
      }
    '' else if config.mySystem.performanceProfile == "balanced" then ''
      # Perfil: BALANCED (Equilibrio estética / rendimiento, ej. Ryzen 3 8 GB RAM)
      decoration {
          blur {
              enabled = true
              size = 6
              passes = 1
          }
          shadow {
              enabled = false
          }
      }
      animations {
          enabled = yes
      }
    '' else ''
      # Perfil: FULL (Experiencia visual completa, ej. Ryzen 7 16 GB RAM)
      decoration {
          blur {
              enabled = true
              size = 8
              passes = 2
          }
          shadow {
              enabled = true
          }
      }
      animations {
          enabled = yes
      }
    '';
  xdg.configFile."hypr/userprefs.conf".text =
    builtins.replaceStrings
      [ "@KB_LAYOUT@"
        "@KB_OPTIONS@"
        "@CURSOR_SENSITIVITY@"
        "@SCROLL_FACTOR@"
        "@HYPR_ACTIVE_BORDER@"
        "@HYPR_BORDER_SIZE@"
        "@HYPR_ROUNDING@"
        "@LOCALE_ARCHIVE@"
      ]
      [ userConfig.kbLayout
        userConfig.kbOptions
        config.mySystem.cursorSensitivity
        config.mySystem.scrollFactor
        config.mySystem.hyprActiveBorder
        (toString config.mySystem.hyprBorderSize)
        (toString config.mySystem.hyprRounding)
        "${pkgs.glibcLocalesUtf8}/lib/locale/locale-archive"
      ]
      (builtins.readFile ../raw_configs/hypr/userprefs.conf);
  xdg.configFile."hypr/windowrules.conf".source = ../raw_configs/hypr/windowrules.conf;
  xdg.configFile."hypr/windowrules-opacity.conf" =
    if isLowPerf then {
      text = "# Perfil LOW (Matte Solid): opacidad 1.0 en todas las ventanas (sin alpha blending)\n";
    } else {
      source = ../raw_configs/hypr/windowrules-opacity.conf;
    };
  xdg.configFile."hypr/wallpaper.png".source = ../raw_configs/hypr/wallpaper.png;
  xdg.configFile."hypr/wallpaper_real.png".source = ../raw_configs/hypr/wallpaper_real.png;
  xdg.configFile."hypr/start_waybar.sh" = {
    executable = true;
    text =
      builtins.replaceStrings
        [ "@LOCALE_ARCHIVE@" ]
        [ "${pkgs.glibcLocalesUtf8}/lib/locale/locale-archive" ]
        (builtins.readFile ../raw_configs/hypr/start_waybar.sh);
  };
  xdg.configFile."hypr/toggle_sunset.sh".source = ../raw_configs/hypr/toggle_sunset.sh;
  xdg.configFile."hypr/scripts".source = ../raw_configs/hypr/scripts;

  # Enlaces declarativos comunes de Waybar (Módulos centralizados, estilos y perfiles)
  xdg.configFile."waybar/modules.json".source = ../raw_configs/waybar/modules.json;
  xdg.configFile."waybar/config.json".text = builtins.toJSON config.mySystem.waybarConfig;
  xdg.configFile."waybar/style.css".text =
    builtins.replaceStrings [ "@WAYBAR_FONT_SIZE@" ] [ config.mySystem.waybarFontSize ]
      (builtins.readFile ../raw_configs/waybar/style.css);
  xdg.configFile."waybar/theme.css".text =
    builtins.replaceStrings
      [ "@WAYBAR_BAR_BG@" ]
      [ (if isLowPerf then "rgba(28, 28, 30, 0.96)" else "rgba(28, 28, 30, 0.65)") ]
      (builtins.readFile ../raw_configs/waybar/theme.css);
  xdg.configFile."waybar/config_vertical.json".source = ../raw_configs/waybar/config_vertical.json;

  # Enlaces declarativos de Rofi parametrizados por host mediante contrato explícito de plantilla
  xdg.configFile."rofi/theme.rasi".text =
    builtins.replaceStrings
      [ "@ROFI_MAIN_BG@" ]
      [ (if isLowPerf then "rgba(15, 15, 18, 0.95)" else "rgba(15, 15, 18, 0.78)") ]
      (builtins.readFile ../raw_configs/rofi/theme.rasi);
  xdg.configFile."rofi/launcher.rasi".text =
    builtins.replaceStrings
      [ "@ROFI_FONT_SIZE@"
        "@ROFI_LAUNCHER_PADDING@"
        "@ROFI_LAUNCHER_COLUMNS@"
        "@ROFI_LAUNCHER_LINES@"
        "@ROFI_LAUNCHER_ICON_SIZE@"
      ]
      [ (toString config.mySystem.fontSize)
        config.mySystem.rofiLauncherPadding
        (toString config.mySystem.rofiLauncherColumns)
        (toString config.mySystem.rofiLauncherLines)
        config.mySystem.rofiLauncherIconSize
      ]
      (builtins.readFile ../raw_configs/rofi/launcher.rasi);
  xdg.configFile."rofi/books.rasi".text =
    builtins.replaceStrings
      [ "@ROFI_FONT_SIZE@"
        "@ROFI_BOOKS_PADDING@"
        "@ROFI_BOOKS_LINES@"
      ]
      [ (toString config.mySystem.fontSize)
        config.mySystem.rofiBooksPadding
        (toString config.mySystem.rofiBooksLines)
      ]
      (builtins.readFile ../raw_configs/rofi/books.rasi);
  xdg.configFile."rofi/config.rasi".text =
    builtins.replaceStrings
      [ "@ROFI_FONT@"
        "@ROFI_WIDTH@"
        "@ROFI_HEIGHT@"
      ]
      [ "JetBrainsMono Nerd Font ${config.mySystem.rofiFontSize}"
        config.mySystem.rofiWidth
        config.mySystem.rofiHeight
      ]
      (builtins.readFile ../raw_configs/rofi/config.rasi);


  # Enlace declarativo de wlogout
  xdg.configFile."wlogout".source = ../raw_configs/wlogout;

  # Enmascaramiento declarativo de servicios redundantes o gestionados vía exec-once en Hyprland
  # - filter-chain.service: PipeWire sin filtros custom
  # - waybar.service: lanzado dinámicamente vía start_waybar.sh en hyprland.conf (evita doble instancia)
  # - hyprpaper.service / hypridle.service: lanzados por exec-once en hyprland.conf (evita doble instancia)
  # - hyprsunset.service: retirado (reemplazado por wlsunset.service)
  # - obex.service: transferencia Bluetooth OBEX sin uso en sesión
  # - gcr-ssh-agent.{service,socket}: agente SSH de GNOME sin uso en esta sesión
  xdg.configFile."systemd/user/filter-chain.service".source =
    config.lib.file.mkOutOfStoreSymlink "/dev/null";
  xdg.configFile."systemd/user/waybar.service".source =
    config.lib.file.mkOutOfStoreSymlink "/dev/null";
  xdg.configFile."systemd/user/hyprpaper.service".source =
    config.lib.file.mkOutOfStoreSymlink "/dev/null";
  xdg.configFile."systemd/user/hypridle.service".source =
    config.lib.file.mkOutOfStoreSymlink "/dev/null";
  xdg.configFile."systemd/user/hyprsunset.service".source =
    config.lib.file.mkOutOfStoreSymlink "/dev/null";
  xdg.configFile."systemd/user/obex.service".source =
    config.lib.file.mkOutOfStoreSymlink "/dev/null";
  xdg.configFile."systemd/user/gcr-ssh-agent.service".source =
    config.lib.file.mkOutOfStoreSymlink "/dev/null";
  xdg.configFile."systemd/user/gcr-ssh-agent.socket".source =
    config.lib.file.mkOutOfStoreSymlink "/dev/null";

  # Drop-in declarativo para cohesión visual Qt6/Hyprland en el agente Polkit
  xdg.configFile."systemd/user/hyprpolkitagent.service.d/override.conf".text = ''
    [Service]
    Environment=QT_QUICK_CONTROLS_STYLE=org.hyprland.style
    Environment=QT_QPA_PLATFORMTHEME=qt6ct
  '';

  # Supresión declarativa de entradas XDG autostart redundantes (PipeWire reemplaza PulseAudio; sin lector Orca ni applet de impresión)
  xdg.configFile."autostart/orca-autostart.desktop".text = ''
    [Desktop Entry]
    Hidden=true
  '';
  xdg.configFile."autostart/print-applet.desktop".text = ''
    [Desktop Entry]
    Hidden=true
  '';
  xdg.configFile."autostart/pulseaudio.desktop".text = ''
    [Desktop Entry]
    Hidden=true
  '';

  # Servicio declarativo para fijar la retroiluminacion del teclado Dell al 50% al iniciar sesion grafica
  systemd.user.services.kbd-backlight = {
    Unit = {
      Description = "Set keyboard backlight to 50% at login";
      ConditionPathExists = "/sys/class/leds/dell::kbd_backlight";
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${config.home.homeDirectory}/.local/bin/set-kbd-backlight-half.sh";
      RemainAfterExit = true;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };

  # Enlace declarativo de portales XDG
  xdg.configFile."xdg-desktop-portal/portals.conf".source = ../raw_configs/xdg-desktop-portal/portals.conf;

  # Enlace declarativo de SwayOSD
  xdg.configFile."swayosd/style.css".text =
    builtins.replaceStrings
      [ "@SWAYOSD_FONT_SIZE@"
        "@SWAYOSD_PADDING@"
      ]
      [ config.mySystem.swayosdFontSize
        config.mySystem.swayosdPadding
      ]
      (builtins.readFile ../raw_configs/swayosd/style.css);

  # Enlaces declarativos de Hyprshell (Selector de ventanas Alt+Tab)
  xdg.configFile."hyprshell/config.toml".source = ../raw_configs/hyprshell/config.toml;
  xdg.configFile."hyprshell/styles.css".text =
    builtins.replaceStrings
      [ "@HYPRSHELL_FONT_SIZE@" ]
      [ config.mySystem.hyprshellFontSize ]
      (builtins.readFile ../raw_configs/hyprshell/styles.css);

  # Configuración declarativa de Swappy (Anotador Wayland)
  xdg.configFile."swappy/config".text = ''
    [Default]
    save_dir=${config.home.homeDirectory}/Imágenes/Capturas
    save_filename_format=Captura_%Y-%m-%d_%H-%M-%S.png
    show_panel=false
    line_size=4
    text_size=18
    text_font=JetBrainsMono Nerd Font
    paint_mode=brush
    early_exit=true
    fill_shape=false
  '';

  # Configuración declarativa del explorador de archivos PCManFM-Qt (Qt6 / Wayland)
  # Aísla miniaturas solo a almacenamiento local, desactiva sondeos de red y enlaza Alacritty + lxqt-archiver
  xdg.configFile."pcmanfm-qt/default/settings.conf" = {
    source = ../raw_configs/pcmanfm-qt/settings.conf;
    force = true;
  };
}
