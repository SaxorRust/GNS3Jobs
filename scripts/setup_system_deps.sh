#!/usr/bin/env bash
set -euo pipefail

# Script de dependencias de sistema para GNS3 3.0.6 en Debian / Kali Rolling
# Uso: sudo ./scripts/setup_system_deps.sh [usuario_objetivo]

TARGET_USER="${1:-${SUDO_USER:-}}"
if [ -z "${TARGET_USER}" ] || [ "${TARGET_USER}" = "root" ]; then
  echo "Error: especifica el usuario no-root o ejecuta el script mediante 'sudo'." >&2
  exit 1
fi

TARGET_HOME="$(getent passwd "${TARGET_USER}" | cut -d: -f6)"
UBRIDGE_SRC="${UBRIDGE_SRC:-${TARGET_HOME}/GNS3/tmp/src/ubridge}"

echo "[1/5] Habilitando arquitectura i386 (requerida para binarios 32-bit como Cisco IOU)..."
dpkg --add-architecture i386
apt-get update

echo "[2/5] Instalando paquetes base (Dynamips, VPCS, busybox-static, libvirt, módulos PyQt6 y librerías i386)..."
apt-get install -y \
  dynamips \
  vpcs \
  busybox-static \
  libvirt-daemon-system \
  python3-pyqt6.qtsvg \
  python3-pyqt6.qtwebsockets \
  libc6:i386 \
  libssl3t64:i386 \
  libgcc-s1:i386

echo "[3/5] Creando enlace simbólico compatible libcrypto.so.4 (i386) si aplica..."
if [ -e /usr/lib/i386-linux-gnu/libcrypto.so.3 ] && [ ! -e /usr/lib/i386-linux-gnu/libcrypto.so.4 ]; then
  ln -s libcrypto.so.3 /usr/lib/i386-linux-gnu/libcrypto.so.4
fi

echo "[4/5] Instalando ubridge en /usr/local/bin..."
if [ -d "${UBRIDGE_SRC}" ]; then
  make -C "${UBRIDGE_SRC}" install
else
  echo "Aviso: no se encontró '${UBRIDGE_SRC}'. Compila e instala ubridge manualmente si lo necesitas."
fi

echo "[5/5] Agregando a '${TARGET_USER}' a los grupos kvm y libvirt..."
usermod -aG kvm,libvirt "${TARGET_USER}"

echo
echo "Listo. Cierra e inicia sesión para aplicar ambos grupos (kvm y libvirt); 'newgrp kvm' solo activa kvm en la subshell actual."
echo "Verificaciones recomendadas:"
echo "  gns3 --version"
echo "  gns3server --version"
echo "  ubridge -v"
echo "  dynamips --help | head -n 5"
echo "  vpcs -v"
echo "  virsh --connect qemu:///system net-list --all"
echo "  ldd <ruta_a_binario_iou_32bit>"
