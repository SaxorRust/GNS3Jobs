# GNS3Jobs

Repositorio de prácticas de redes, topologías Cisco y documentación técnica de despliegue y resolución de incidencias en **GNS3 (`3.0.6`)** sobre Linux.

---

## Documentación técnica

- **[`docs/instalacion_gns3_debian_kali.md`](docs/instalacion_gns3_debian_kali.md)** — Despliegue nativo de GNS3 `3.0.6` en Debian / Kali Rolling (`venv` con `PyQt6`, compilación de `ubridge` con `setcap`, soporte 32-bit `i386` para IOU y `KVM`).
- **[`docs/hallazgos_y_resolucion.md`](docs/hallazgos_y_resolucion.md)** — Análisis de causa raíz e incidencias resueltas (código fuente de GNS3, conversión de discos auxiliares `QCOW2`, calibración `Idle-PC`, bridging L2 sobre Wi-Fi vs nodo `NAT`/`virbr0` y PAT clásico vs NVI en Cisco IOS).
- **[`docs/plataformas_y_entorno_gns3.md`](docs/plataformas_y_entorno_gns3.md)** — Arquitectura de directorios y matriz de plataformas/motores soportados (`Dynamips`, `QEMU`, `IOU`, `VPCS`, `NAT`).

## Automatización

- **[`scripts/setup_system_deps.sh`](scripts/setup_system_deps.sh)** — Script Bash para habilitar `i386`, instalar paquetes base (`dynamips`, `vpcs`, `libvirt`, módulos `PyQt6`, librerías 32-bit), enlazar `libcrypto.so.4`, instalar `ubridge` y asignar grupos `kvm`/`libvirt`.

## Topologías disponibles

- **[`topologias/ConectividadBasicaPAT/`](topologias/ConectividadBasicaPAT/README.md)** — Laboratorio con router Cisco `7200` (`R1`), servidores DHCP para `PC1`/`PC2` (`VPCS`), enlace `NAT1` (`virbr0`) y configuración PAT (`ip nat inside source ... overload`).
- **[`topologias/OSPFareaSimpleBasica/`](topologias/OSPFareaSimpleBasica/README.md)** — Laboratorio OSPFv2 en área única (`area 0`) multi-plataforma (`c7200` Dynamips, `Cisco IOSv` QEMU, `IOU L3`/`L2` y `VPCS`) con `passive-interface`, enlace Ethernet punto a punto y respaldo de configuración para `CiscoIOSv-1`.

## Estructura del repositorio

```text
.
├── .gitignore
├── README.md
├── docs/
│   ├── hallazgos_y_resolucion.md
│   ├── instalacion_gns3_debian_kali.md
│   └── plataformas_y_entorno_gns3.md
├── scripts/
│   └── setup_system_deps.sh
└── topologias/
    ├── ConectividadBasicaPAT/
    │   ├── README.md
    │   ├── conectividad basica.gns3
    │   └── project-files/
    └── OSPFareaSimpleBasica/
        ├── Diagrama de red.png
        ├── README.md
        ├── OSPF2basico.gns3
        ├── configs/
        │   └── CiscoIOSv-1.cfg
        └── project-files/
```
