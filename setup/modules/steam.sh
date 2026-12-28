#!/usr/bin/env bash
# Módulo Nivel 1: Steam nativo, soporte de mandos y controladores Mesa 32-bit (i386)

install_module_steam() {
    echo "=> [Módulo: steam] Aprovisionando Steam nativo, mandos y Mesa 32 bits..."
    ensure_i386_multiarch

    echo "steam steam/question select I AGREE" | debconf-set-selections 2>/dev/null || true
    echo "steam steam/license note" | debconf-set-selections 2>/dev/null || true

    apt-get install -y --no-install-recommends \
        steam-installer \
        steam-devices \
        mesa-vulkan-drivers:i386 \
        libgl1-mesa-dri:i386 || apt-get install -y --no-install-recommends -t trixie-backports \
        steam-installer \
        steam-devices \
        mesa-vulkan-drivers:i386 \
        libgl1-mesa-dri:i386 || true
}
