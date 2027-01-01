#!/usr/bin/env bash
# Módulo Nivel 1: Cliente VPN WireGuard (wireguard-tools + openresolv)

install_module_vpn() {
    echo "=> [Módulo: vpn] Aprovisionando wireguard-tools y openresolv..."

    apt_install \
        wireguard-tools \
        openresolv

    # Directorio de perfiles WireGuard con permisos estrictos (sin versionar claves en Git)
    install -d -m 700 -o root -g root /etc/wireguard

    echo "=> [Módulo: vpn] Listo (arranque manual por defecto)."
    echo "   Importa el perfil del equipo con: vpn-ctl import <archivo.conf>"
}
