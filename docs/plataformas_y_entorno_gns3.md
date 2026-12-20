# Arquitectura del entorno y plataformas soportadas en GNS3

Referencia de estructura de directorios, motores de emulación y requisitos técnicos de las plataformas Cisco soportadas en este laboratorio con **GNS3 `3.0.6`**.

---

## 1. Estructura estándar del directorio de trabajo (`~/GNS3`)

```text
~/GNS3/
├── appliances/   # Templates .gns3a importados por GNS3
├── configs/      # Plantillas base de startup-config (IOS, IOU, VPCS)
├── images/
│   ├── IOS/      # Imágenes Dynamips (c7200, etc.)
│   ├── IOU/      # Binarios Cisco IOU (ELF 32-bit i386, permisos 755)
│   └── QEMU/     # Discos virtuales IOSv / IOSvL2 (.vmdk / .qcow2)
├── projects/     # Proyectos de GNS3
├── symbols/      # Símbolos personalizados
└── tmp/          # Temporales, fuentes compiladas (ubridge) y staging de .gns3a
```

---

## 2. Matriz de plataformas y motores de emulación

| Plataforma / Rol | Motor GNS3 | Formato de imagen típico | Requisitos clave en host Linux | Notas operativas |
|---|---|---|---|---|
| **Cisco 7200** (Router) | `dynamips` | `.bin` (ej. `15.2(4)M7`) | Paquete `dynamips`, valor `Idle-PC` calibrado | Reiniciar desde GNS3 (`Stop`/`Start`), no usar `reload` en consola IOS. |
| **Cisco IOSv** (Router L3) | `qemu` | `.vmdk` / `.qcow2` (`hda`) + disco auxiliar `QCOW2` (`hdb`) | `qemu-system-x86`, acceso a `/dev/kvm` | Convertir `IOSv_startup_config.img` raw a `.qcow2` para autodescubrimiento en BD. |
| **Cisco IOSvL2** (Switch Multicapa) | `qemu` | `.vmdk` / `.qcow2` | `qemu-system-x86`, acceso a `/dev/kvm` | Soporta switching L2/L3; usar `high_iron_20200929` (evitar `15.2(4.0.55)E` por fallo `Overflow(4)`, ver [`hallazgos_y_resolucion.md`](hallazgos_y_resolucion.md#33-fallo-de-cisco-iosvl2-1524055e-bajo-qemukvm)). |
| **Cisco IOU L2 / L3** | `iou` | Binario `ELF 32-bit i386` (`chmod 755`) | Arquitectura `i386`, `libc6:i386`, `libssl3t64:i386`, symlink `libcrypto.so.4`, `ubridge`, `~/.iourc` | GNS3 `3.0.6` usa `ubridge` (`iol_bridge`) en lugar de `iouyap`. |
| **VPCS** (Hosts ligeros) | `vpcs` | Integrado (`/usr/bin/vpcs`) | Paquete `vpcs` | Soporta cliente DHCP y utilidades básicas (`ping`, `trace`, `save`). |
| **NAT integrado** | `nat` (`builtin`) | Integrado | `libvirt-daemon-system` y red `default` (`virbr0`) activa | Alternativa fiable para salida a Internet cuando el host usa Wi-Fi en modo `managed`. |

---

## 3. Ubicaciones clave de configuración en Linux

- **Datos, imágenes y proyectos locales:** `~/GNS3`
- **Configuración y base de datos del controlador (`3.0.6`):** `~/.config/GNS3/3.0/gns3_controller.db`
- **Entorno virtual Python de GNS3:** `~/.local/share/gns3-venv`
- **Binarios en `$PATH`:** `~/.local/bin/gns3`, `~/.local/bin/gns3server`, `/usr/local/bin/ubridge`

---

## 4. Arsenal previsto para Ciberseguridad, SOC y CyberOps (Fase 3+)

Para laboratorios de **defensa, visibilidad SOC, análisis forense de red y pentesting controlado**, se priorizan plataformas abiertas sobre **QEMU/KVM** y **Docker** junto a imágenes **Cisco CML (`IOSv` / `IOSvL2`)**:

| Rol de seguridad / red | Plataforma / Appliance sugerido | Motor GNS3 | Uso principal en laboratorio |
|---|---|---|---|
| **Firewall perimetral / DMZ** | `OPNsense` / `pfSense` / `VyOS` | `qemu` | Segmentación por zonas, NAT, VPN (IPsec/WireGuard), reglas stateful |
| **Routing abierto / BGP** | `FRRouting (FRR)` / `VyOS` | `docker` / `qemu` | Topologías dual-homed BGP/OSPF multi-vendor |
| **NIDS / Visibilidad de red** | `Suricata` / `Zeek` | `docker` / `qemu` | Inspección en puerto SPAN (`monitor session` en `IOSvL2`) y análisis de protocolos |
| **SIEM / Telemetría SOC** | `Wazuh` / `syslog-ng` + colector NetFlow | `docker` / `qemu` | Centralización de Syslog, SNMPv3, NTP y correlación de alertas |
| **Análisis forense / Pentest** | `Kali Linux` / `Alpine` + `tshark` | `qemu` / `docker` | Auditoría controlada, captura PCAP dirigida e inspección de artefactos |

> **Regla de contención (OPSEC):** las topologías con tráfico de ataque simulado, escaneos activos o análisis forense deben operar en **segmentos aislados sin nodo `NAT`/`Cloud`**, usando snapshots `QCOW2` limpios.
