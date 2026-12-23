#!/usr/bin/env bash
set -euo pipefail

# Configuración base para Admin-Server (Debian Bookworm Headless en GNS3)
# IP asignada en laboratorio: 192.168.33.14/28, gateway 192.168.33.1

cat <<'EOF' > /etc/network/interfaces
auto eth0
iface eth0 inet static
    address 192.168.33.14
    netmask 255.255.255.240
    gateway 192.168.33.1
EOF

# Nota: si el contenedor se ejecuta sin acceso a apt dentro del lab aislado,
# construir previamente una imagen local con:
#   rsyslog chrony openssh-client tftpd-hpa nginx-light tcpdump iproute2 iputils-ping
if command -v apt-get >/dev/null 2>&1; then
  echo "Para instalar servicios de administración (en entorno con salida previa o Dockerfile):"
  echo "  apt-get update && apt-get install -y rsyslog chrony openssh-client tftpd-hpa nginx-light tcpdump iproute2 iputils-ping"
fi

if [ -f /etc/rsyslog.conf ]; then
  sed -i 's/^#module(load="imudp")/module(load="imudp")/' /etc/rsyslog.conf
  sed -i 's/^#input(type="imudp" port="514")/input(type="imudp" port="514")/' /etc/rsyslog.conf
fi
