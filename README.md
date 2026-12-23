# GNS3Jobs

[![Security & Privacy Check](https://github.com/SaxorRust/GNS3Jobs/actions/workflows/security-privacy.yml/badge.svg)](https://github.com/SaxorRust/GNS3Jobs/actions/workflows/security-privacy.yml)

Repositorio de laboratorios de redes, seguridad de infraestructura y operación técnica sobre **GNS3 (`3.0.6`)** en Linux (Debian / Kali Rolling), construido con enfoque **BYOI** (*Bring Your Own Image*), documentación de causa raíz y controles automatizados de higiene y privacidad.

---

## Laboratorios disponibles

| ID | Topología | Enfoque / Tecnologías | Motores GNS3 | Configuraciones legibles |
|---|---|---|---|---|
| **01** | [`01-conectividad-pat`](topologias/01-conectividad-pat/README.md) | DHCP Server, NAT Overload (PAT), salida vía `virbr0` | `Dynamips`, `VPCS`, `NAT` | [`R1.cfg`](topologias/01-conectividad-pat/configs/R1.cfg), [`PC1`](topologias/01-conectividad-pat/configs/PC1.vpc), [`PC2`](topologias/01-conectividad-pat/configs/PC2.vpc) |
| **02** | [`02-ospf-area-simple`](topologias/02-ospf-area-simple/README.md) | OSPFv2 (`area 0`), `passive-interface`, enlace P2P, Serial HDLC, switching L2 | `Dynamips`, `QEMU (IOSv)`, `IOU L3/L2`, `VPCS` | [`R1.cfg`](topologias/02-ospf-area-simple/configs/R1.cfg), [`R2.cfg`](topologias/02-ospf-area-simple/configs/R2.cfg), [`IOU1.cfg`](topologias/02-ospf-area-simple/configs/IOU1.cfg), [`IOU2.cfg`](topologias/02-ospf-area-simple/configs/IOU2.cfg), [`CiscoIOSv-1.cfg`](topologias/02-ospf-area-simple/configs/CiscoIOSv-1.cfg) |
| **03** | [`03-ensa-enterprise-security`](topologias/03-ensa-enterprise-security/README.md) | Integradora CCNA 3 ENSA: OSPF tuneado, Static NAT + PAT Pool, ACLs con `log`, **SSHv2**, Syslog, NTP, SNMPv3, Port-Security | `Dynamips`, `QEMU (IOSv/IOSvL2)`, `Docker (Debian)`, `VPCS` | [`BD-1.cfg`](topologias/03-ensa-enterprise-security/configs/BD-1.cfg), [`BD-2.cfg`](topologias/03-ensa-enterprise-security/configs/BD-2.cfg), [`BD-3.cfg`](topologias/03-ensa-enterprise-security/configs/BD-3.cfg), [`PP-1.cfg`](topologias/03-ensa-enterprise-security/configs/PP-1.cfg), [`PP-2.cfg`](topologias/03-ensa-enterprise-security/configs/PP-2.cfg), [`PP-3.cfg`](topologias/03-ensa-enterprise-security/configs/PP-3.cfg), [`SW-CORE.cfg`](topologias/03-ensa-enterprise-security/configs/SW-CORE.cfg) |

---

## Documentación técnica

- **[`docs/instalacion_gns3_debian_kali.md`](docs/instalacion_gns3_debian_kali.md)** — Despliegue nativo de GNS3 `3.0.6` en Debian / Kali Rolling (`venv` con `PyQt6`, compilación de `ubridge` con `setcap`, soporte 32-bit `i386` para IOU y `KVM`).
- **[`docs/hallazgos_y_resolucion.md`](docs/hallazgos_y_resolucion.md)** — Análisis de causa raíz e incidencias resueltas (código fuente de GNS3, conversión de discos auxiliares `QCOW2`, calibración `Idle-PC`, aislamiento de `xml.cisco.com` en `127.0.0.127`, bridging L2 sobre Wi-Fi vs nodo `NAT`/`virbr0` y PAT clásico vs NVI en Cisco IOS).
- **[`docs/plataformas_y_entorno_gns3.md`](docs/plataformas_y_entorno_gns3.md)** — Arquitectura de directorios, matriz de plataformas soportadas (`Dynamips`, `QEMU`, `IOU`, `VPCS`, `NAT`) y arsenal abierto previsto para Ciberseguridad/SOC.
- **Casos de troubleshooting y análisis de paquetes (`tshark` / *crashdumps*):**
  - [`01-dhcp-wifi-y-pat-nvi.md`](docs/casos_troubleshooting/01-dhcp-wifi-y-pat-nvi.md) — Evidencia `tshark` del fallo DHCP sobre Wi-Fi `managed`, error de sintaxis NVI y PAT operativo en `virbr0`.
  - [`02-ospf-serial-hdlc-y-passive-interface.md`](docs/casos_troubleshooting/02-ospf-serial-hdlc-y-passive-interface.md) — Inspección de Cisco HDLC/SLARP, parámetros *Hello* OSPF y fuga multicast antes de `passive-interface`.
  - [`03-crashdump-iosvl2-qemu-kvm.md`](docs/casos_troubleshooting/03-crashdump-iosvl2-qemu-kvm.md) — Triaje sanitizado de corrupción de memoria y excepción `Overflow(4)` en `Cisco IOSvL2` (`15.2(4.0.55)E`).

## Automatización, seguridad e higiene

- **[`.github/workflows/security-privacy.yml`](.github/workflows/security-privacy.yml)** — Pipeline de GitHub Actions que ejecuta detección de secretos (`Gitleaks`), auditoría de privacidad/rutas y validación estructural/postura de topologías (`network-lint`).
- **[`.github/scripts/check_privacy.sh`](.github/scripts/check_privacy.sh)** — Script de verificación para impedir la subida de binarios propietarios, licencias IOU, capturas PCAP, volcados locales o rutas personales.
- **[`.github/scripts/check_network_repo.py`](.github/scripts/check_network_repo.py)** — Auditoría automatizada de JSON `.gns3`, completitud de `configs/` y reglas básicas de seguridad en configuraciones Cisco.
- **[`scripts/setup_system_deps.sh`](scripts/setup_system_deps.sh)** — Script Bash para habilitar `i386`, instalar paquetes base (`dynamips`, `vpcs`, `libvirt`, módulos `PyQt6`, librerías 32-bit), enlazar `libcrypto.so.4`, instalar `ubridge` y asignar grupos `kvm`/`libvirt`.

## Estructura del repositorio

```text
.
├── .github/
│   ├── scripts/
│   │   ├── check_network_repo.py
│   │   └── check_privacy.sh
│   └── workflows/
│       └── security-privacy.yml
├── .gitignore
├── README.md
├── docs/
│   ├── casos_troubleshooting/
│   │   ├── 01-dhcp-wifi-y-pat-nvi.md
│   │   ├── 02-ospf-serial-hdlc-y-passive-interface.md
│   │   └── 03-crashdump-iosvl2-qemu-kvm.md
│   ├── hallazgos_y_resolucion.md
│   ├── instalacion_gns3_debian_kali.md
│   └── plataformas_y_entorno_gns3.md
├── scripts/
│   └── setup_system_deps.sh
└── topologias/
    ├── 01-conectividad-pat/
    │   ├── 01-conectividad-pat.gns3
    │   ├── README.md
    │   ├── configs/
    │   │   ├── PC1.vpc
    │   │   ├── PC2.vpc
    │   │   └── R1.cfg
    │   └── project-files/
    ├── 02-ospf-area-simple/
    │   ├── 02-ospf-area-simple.gns3
    │   ├── README.md
    │   ├── configs/
    │   │   ├── CiscoIOSv-1.cfg
    │   │   ├── IOU1.cfg
    │   │   ├── IOU2.cfg
    │   │   ├── PC1.vpc
    │   │   ├── PC2.vpc
    │   │   ├── PC3.vpc
    │   │   ├── PC4.vpc
    │   │   ├── R1.cfg
    │   │   └── R2.cfg
    │   ├── diagrama.png
    │   └── project-files/
    └── 03-ensa-enterprise-security/
        ├── 03-ensa-enterprise-security.gns3
        ├── README.md
        ├── configs/
        │   ├── BD-1.cfg .. BD-3.cfg
        │   ├── ISP-Edge.cfg
        │   ├── PP-1.cfg .. PP-3.cfg
        │   ├── SW-CORE.cfg
        │   ├── admin-server-setup.sh
        │   └── *.vpc
        └── project-files/
```
