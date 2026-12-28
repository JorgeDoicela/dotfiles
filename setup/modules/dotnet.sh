#!/usr/bin/env bash
# Módulo Nivel 1: Ecosistema oficial .NET SDK desde repositorio Microsoft

install_module_dotnet() {
    echo "=> [Módulo: dotnet] Aprovisionando repositorio Microsoft y dotnet-sdk-10.0..."
    mkdir -p /usr/share/keyrings /etc/apt/sources.list.d
    safe_copy "$CURRENT_DIR/keyrings/microsoft-prod.gpg" /usr/share/keyrings/microsoft-prod.gpg
    safe_copy "$CURRENT_DIR/etc/microsoft-prod.list" /etc/apt/sources.list.d/microsoft-prod.list

    apt-get update
    # NOTA DE VERSIÓN: Se instala dotnet-sdk-10.0 desde el repositorio de Microsoft para Debian 13.
    # REVISIÓN OBLIGATORIA: Verificar periódicamente si esta versión sigue siendo la recomendada.
    apt-get install -y --no-install-recommends dotnet-sdk-10.0 || true
}
