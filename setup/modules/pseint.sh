#!/usr/bin/env bash
# Módulo Nivel 1: PSeInt en /opt/pseint con wrappers, iconos y lanzador XDG

install_module_pseint() {
    local pseint_version="20250314"
    echo "=> [Módulo: pseint] Verificando PSeInt ${pseint_version} en /opt/pseint..."

    if [ ! -d "/opt/pseint" ]; then
        echo "=> Descargando e instalando PSeInt ${pseint_version}..."
        local pseint_tmp
        pseint_tmp="$(mktemp /tmp/pseint-XXXXXX.tgz)"
        if curl -fLo "$pseint_tmp" "https://downloads.sourceforge.net/project/pseint/${pseint_version}/pseint-l64-${pseint_version}.tgz"; then
            tar -xzf "$pseint_tmp" -C /opt/
        fi
        rm -f "$pseint_tmp"
    fi

    if [ -d "/opt/pseint" ]; then
        rm -f /usr/local/bin/pseint /usr/local/bin/wxpseint
        cat <<'EOF' > /usr/local/bin/pseint
#!/bin/sh
exec /opt/pseint/pseint "$@"
EOF
        cat <<'EOF' > /usr/local/bin/wxpseint
#!/bin/sh
exec /opt/pseint/wxPSeInt "$@"
EOF
        chmod 755 /usr/local/bin/pseint /usr/local/bin/wxpseint

        local icon_size
        for icon_size in 16 32 48 64 128; do
            if [ -f "/opt/pseint/imgs/icon${icon_size}.png" ]; then
                install -Dm644 "/opt/pseint/imgs/icon${icon_size}.png" "/usr/share/icons/hicolor/${icon_size}x${icon_size}/apps/pseint.png"
            fi
        done
        if [ -f "/opt/pseint/imgs/icon128.png" ]; then
            install -Dm644 "/opt/pseint/imgs/icon128.png" "/usr/share/pixmaps/pseint.png"
        fi

        cat <<'EOF' > /usr/share/applications/pseint.desktop
[Desktop Entry]
Version=1.0
Name=PSeInt
GenericName=IDE de Pseudocódigo
GenericName[es]=IDE de Pseudocódigo
Comment=Entorno de desarrollo educativo para pseudocódigo
Comment[es]=Entorno de desarrollo educativo para pseudocódigo
Exec=wxpseint %F
Icon=pseint
Terminal=false
Type=Application
Categories=Development;Education;IDE;
MimeType=text/x-pseint;
StartupNotify=true
EOF
        chmod 644 /usr/share/applications/pseint.desktop
        command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database /usr/share/applications 2>/dev/null || true
    fi
}
