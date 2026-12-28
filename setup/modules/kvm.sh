#!/usr/bin/env bash
# Módulo Nivel 1: Virtualización nativa KVM/QEMU + libvirt + virt-manager bajo demanda (/home/vms)

install_module_kvm() {
    echo "=> [Módulo: kvm] Aprovisionando KVM/QEMU + libvirt bajo demanda (/home/vms)..."
    apt-get install -y --no-install-recommends \
        qemu-kvm \
        qemu-utils \
        libvirt-daemon-system \
        libvirt-clients \
        virt-manager \
        gir1.2-spiceclientgtk-3.0 \
        dnsmasq-base \
        ovmf || true

    usermod -aG kvm,libvirt "$CURRENT_USER" || true
    mkdir -p /home/vms/iso
    chown root:libvirt /home/vms /home/vms/iso
    chmod 2775 /home/vms /home/vms/iso

    systemctl enable --now libvirtd.socket 2>/dev/null || true
    systemctl start libvirtd.service 2>/dev/null || true

    if command -v virsh >/dev/null 2>&1; then
        if virsh pool-info default >/dev/null 2>&1; then
            CURRENT_POOL_TARGET="$(virsh pool-dumpxml default | grep -oP '(?<=<path>).*(?=</path>)' || true)"
            if [ "$CURRENT_POOL_TARGET" != "/home/vms" ]; then
                virsh pool-destroy default 2>/dev/null || true
                virsh pool-undefine default 2>/dev/null || true
                virsh pool-define-as default dir --target /home/vms || true
            fi
        else
            virsh pool-define-as default dir --target /home/vms || true
        fi
        virsh pool-autostart default 2>/dev/null || true
        virsh pool-start default 2>/dev/null || true
        if virsh net-info default >/dev/null 2>&1; then
            virsh net-autostart default 2>/dev/null || true
        fi
    fi

    # Mantener libvirt y virtlogd en socket activation (0 MB RAM en reposo)
    systemctl disable --now libvirtd.service virtlogd.service 2>/dev/null || true
    systemctl enable --now libvirtd.socket virtlogd.socket 2>/dev/null || true
}
