#!/usr/bin/env bash
# Módulo Nivel 1: Docker desacoplado en /home/docker con socket activation bajo demanda

install_module_docker() {
    echo "=> [Módulo: docker] Configurando Docker en /home/docker (socket activation)..."
    mkdir -p /home/docker /etc/docker
    safe_copy "$CURRENT_DIR/etc/docker-daemon.json" /etc/docker/daemon.json
    chmod 644 /etc/docker/daemon.json

    apt-get install -y --no-install-recommends \
        docker.io \
        docker-cli || true

    if getent group docker >/dev/null 2>&1; then
        usermod -aG docker "$CURRENT_USER" || true
    fi

    if systemctl list-unit-files docker.socket >/dev/null 2>&1; then
        systemctl disable --now docker.service containerd.service 2>/dev/null || true
        systemctl enable --now docker.socket 2>/dev/null || true
    fi
}
