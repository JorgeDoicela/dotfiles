#!/usr/bin/env bash
# Módulo Nivel 1: Stack Wine 10 multiarch (64/32 bits) + Winetricks para e-Sword aislado

install_module_wine() {
    echo "=> [Módulo: wine] Aprovisionando Wine multiarch (wine, wine64, wine32:i386, winetricks, cabextract)..."
    ensure_i386_multiarch

    apt-get install -y --no-install-recommends \
        wine \
        wine64 \
        wine32:i386 \
        winetricks \
        cabextract || true
}
