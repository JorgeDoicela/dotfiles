#!/usr/bin/env bash
# Módulo Nivel 1: Suite Antigravity (APT antigravity-app + enlaces /opt/antigravity-ide y /opt/agy)

install_module_antigravity() {
    echo "=> [Módulo: antigravity] Aprovisionando repositorio APT y enlaces /opt..."
    mkdir -p /etc/apt/keyrings /etc/apt/sources.list.d
    safe_copy "$CURRENT_DIR/keyrings/antigravity-repo-key.gpg" /etc/apt/keyrings/antigravity-repo-key.gpg
    safe_copy "$CURRENT_DIR/etc/antigravity-app.list" /etc/apt/sources.list.d/antigravity-app.list

    apt-get update
    apt-get install -y --no-install-recommends antigravity-app || true

    if [ -x "/opt/antigravity-ide/antigravity-ide" ]; then
        ln -sfn /opt/antigravity-ide/antigravity-ide /usr/local/bin/antigravity-ide
    fi
    if [ -x "/opt/agy/agy" ]; then
        ln -sfn /opt/agy/agy /usr/local/bin/agy
    fi
}
