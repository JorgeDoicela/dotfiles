#!/usr/bin/env bash
# Módulo Nivel 1: Herramientas de análisis de red y depuración móvil (Wireshark, TShark, ADB)

install_module_netsec() {
    echo "=> [Módulo: netsec] Aprovisionando wireshark, tshark y adb..."
    echo "wireshark-common wireshark-common/install-setuid boolean true" | debconf-set-selections 2>/dev/null || true

    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        wireshark \
        tshark \
        adb || true

    if getent group wireshark >/dev/null 2>&1; then
        usermod -aG wireshark "$CURRENT_USER" || true
    fi
}
