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
| **Debian Headless** (Servicios) | `docker` | Imagen Docker `debian:bookworm-slim` | Servicio `docker` y usuario en grupo `docker` | Contenedor ligero para Syslog, NTP, SSH y clientes de prueba (`console_type: telnet`). |
| **Security Onion (CyberOps)** | `qemu` | `.qcow2` convertido desde `.ova` (`sata`) | `qemu-system-x86`, `/dev/kvm`, `4096 MB` RAM, `2 vCPU`, `3x e1000` | Consola `vnc`; usar `eth0` para gestión y `eth1` en modo promiscuo hacia puerto SPAN de `IOSvL2`. |

---

## 3. Ubicaciones clave de configuración en Linux

- **Datos, imágenes y proyectos locales:** `~/GNS3`
- **Configuración y base de datos del controlador (`3.0.6`):** `~/.config/GNS3/3.0/gns3_controller.db`
- **Entorno virtual Python de GNS3:** `~/.local/share/gns3-venv`
- **Binarios en `$PATH`:** `~/.local/bin/gns3`, `~/.local/bin/gns3server`, `/usr/local/bin/ubridge`

---

## 4. Arsenal de Ciberseguridad, SOC y Firewalls Open Source (Fase 3+)

Para laboratorios de **defensa, visibilidad SOC, análisis forense de red y pentesting controlado**, se priorizan plataformas abiertas sobre **QEMU/KVM** y **Docker** junto a imágenes **Cisco CML (`IOSv` / `IOSvL2`)**:

| Rol de seguridad / red | Plataforma / Appliance | Motor GNS3 | Estado / Fuente oficial |
|---|---|---|---|
| **NIDS / SIEM / Forense SOC** | `Security Onion (CyberOps 16.04.6.5)` | `qemu` (`sata`, `e1000`) | **Integrado local** (`cyberops-security-onion-16.04.qcow2` convertido desde OVA) |
| **Servicios Linux / Control** | `Debian Headless (Bookworm)` / `Kali` | `docker` | **Integrado local** (`debian:bookworm-slim`, `kalilinux/kali-rolling`) |
| **Firewall perimetral / DMZ** | `OPNsense` / `pfSense CE` / `IPFire` | `qemu` | Descarga oficial (`opnsense.org/download`, `pfsense.org/download`, `ipfire.org/downloads`; ISO/nano instalable sobre disco `.qcow2` vacío) |
| **Routing / Firewall CLI** | `VyOS` / `FRRouting (FRR)` | `qemu` / `docker` | Imágenes rolling oficiales (`vyos.io`) / contenedor `quay.io/frrouting/frr` |

> **Regla de contención (OPSEC):** las topologías con tráfico de ataque simulado, escaneos activos o instancias legadas como `Security Onion 16.04` deben operar en **segmentos aislados sin nodo `NAT`/`Cloud`**, usando *linked clones* `QCOW2` limpios.
