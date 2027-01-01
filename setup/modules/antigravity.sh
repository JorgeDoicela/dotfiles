#!/usr/bin/env bash
# Módulo Nivel 1: Suite Antigravity (APT antigravity-app + enlaces /opt/antigravity-ide y /opt/agy)

install_module_antigravity() {
    echo "=> [Módulo: antigravity] Aprovisionando repositorio APT y enlaces /opt..."
    mkdir -p /etc/apt/keyrings /etc/apt/sources.list.d
    safe_copy "$CURRENT_DIR/keyrings/antigravity-repo-key.gpg" /etc/apt/keyrings/antigravity-repo-key.gpg
    safe_copy "$CURRENT_DIR/etc/antigravity-app.list" /etc/apt/sources.list.d/antigravity-app.list

    apt-get update
    apt_install antigravity-app

    if [ -x "/opt/antigravity-ide/antigravity-ide" ]; then
        if [ -f "/opt/antigravity-ide/chrome-sandbox" ]; then
            chmod 4755 /opt/antigravity-ide/chrome-sandbox
        fi
        ln -sfn /opt/antigravity-ide/antigravity-ide /usr/local/bin/antigravity-ide
        cat <<'EOF' > /usr/share/applications/antigravity-ide.desktop
[Desktop Entry]
Name=Antigravity IDE
Comment=AI-first Standalone IDE built on VS Code
Exec=/usr/local/bin/antigravity-ide %F
Icon=/opt/antigravity-ide/resources/app/resources/linux/code.png
Type=Application
StartupNotify=true
Categories=Utility;TextEditor;Development;IDE;
MimeType=text/plain;inode/directory;
Actions=new-empty-window;

[Desktop Action new-empty-window]
Name=New Empty Window
Exec=/usr/local/bin/antigravity-ide --new-window %F
EOF
        chmod 644 /usr/share/applications/antigravity-ide.desktop
        command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database /usr/share/applications 2>/dev/null || true
    fi
    if [ -x "/opt/agy/agy" ]; then
        ln -sfn /opt/agy/agy /usr/local/bin/agy
    fi
}
