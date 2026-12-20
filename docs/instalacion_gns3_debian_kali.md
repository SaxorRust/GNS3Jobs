# Instalación nativa de GNS3 3.0.6 en Kali Linux / Debian

Guía técnica para desplegar **GNS3 `3.0.6`** de forma nativa en distribuciones basadas en Debian (`kali-rolling` / Debian Testing) con soporte para **QEMU/KVM**, **Dynamips**, **VPCS** e **IOU (32-bit)**, aislando el cliente/servidor en un entorno virtual de Python.

---

## 1. Requisitos previos del sistema

- **Arquitectura:** `x86_64` con virtualización por hardware habilitada (`Intel VT-x` o `AMD-V`, `/dev/kvm` accesible).
- **Herramientas base:** `python3` (`venv`), `qemu-system-x86`, `qemu-utils`, `wireshark`, `gcc`, `make`, `git`, `libpcap-dev`, `libcap2-bin`, `python3-pyqt6`.
- **Directorio de trabajo sugerido para GNS3:** `~/GNS3`

---

## 2. Consideraciones clave de empaquetado (Debian / Kali Rolling)

1. **Ausencia de `gns3-gui`, `gns3-server` y `ubridge` en `apt`:**
   - En repositorios de `kali-rolling` están disponibles `dynamips`, `vpcs` y `libvirt-daemon-system`, pero **no** `gns3-gui`, `gns3-server` ni `ubridge`.
   - **Solución:** instalar `gns3-server` y `gns3-gui` (`3.0.6`, compatibles hasta `Python 3.14`) dentro de un `venv` con `--system-site-packages` para reutilizar `PyQt6` del sistema sin contaminar paquetes del SO.
2. **Submódulos adicionales de `PyQt6`:**
   - `gns3/qt/__init__.py` exige `PyQt6.QtSvg`, `PyQt6.QtSvgWidgets` y `PyQt6.QtWebSockets`.
   - En Debian/Kali corresponden a los paquetes `python3-pyqt6.qtsvg` y `python3-pyqt6.qtwebsockets`.
3. **`ubridge` reemplaza a `iouyap` en GNS3 `3.0.6`:**
   - Al revisar `gns3server/compute/iou/iou_vm.py`, GNS3 `3.0.6` gestiona los enlaces de IOU mediante `ubridge` (`iol_bridge`), por lo que no es necesario compilar `iouyap` ni instalar `bison`.
4. **Soporte `i386` para binarios Cisco IOU (`ELF 32-bit`):**
   - Los binarios IOU son ejecutables de 32 bits que enlazan dinámicamente contra `libcrypto.so.4`, `libc.so.6`, `libpthread.so.0`, `libm.so.6`, `libdl.so.2` y `libgcc_s.so.1`.
   - En sistemas modernos con OpenSSL 3 (`libssl3t64:i386` / `libcrypto.so.3`), tras habilitar la arquitectura `i386`, se requiere crear el enlace simbólico `/usr/lib/i386-linux-gnu/libcrypto.so.4 -> libcrypto.so.3`.
   - Además, IOU requiere un archivo de licencia `~/.iourc` válido asociado al `<hostname>` local (no incluido ni generado por este repositorio; ver anomalía y mitigación de `xml.cisco.com` vía `127.0.0.127` en `/etc/hosts` dentro de [`hallazgos_y_resolucion.md`](hallazgos_y_resolucion.md#34-anomal%C3%ADa-de-licencia-en-cisco-iou-iourc-y-aislamiento-de-xmlciscocom)).

---

## 3. Instalación en espacio de usuario (sin `sudo`)

### 3.1. Entorno virtual de `gns3-server` y `gns3-gui`

```bash
mkdir -p ~/.local/share ~/.local/bin
python3 -m venv --system-site-packages ~/.local/share/gns3-venv
~/.local/share/gns3-venv/bin/pip install --upgrade pip
~/.local/share/gns3-venv/bin/pip install gns3-server gns3-gui
```

Crear enlaces simbólicos en `~/.local/bin` (asegurándose de que esté en `$PATH`):

```bash
ln -sf ~/.local/share/gns3-venv/bin/gns3 ~/.local/bin/gns3
ln -sf ~/.local/share/gns3-venv/bin/gns3server ~/.local/bin/gns3server
```

### 3.2. Compilación de `ubridge`

```bash
mkdir -p ~/GNS3/tmp/src
git clone --depth 1 https://github.com/GNS3/ubridge.git ~/GNS3/tmp/src/ubridge
make -C ~/GNS3/tmp/src/ubridge
```

---

## 4. Dependencias y permisos del sistema (con `sudo`)

El script [`scripts/setup_system_deps.sh`](../scripts/setup_system_deps.sh) automatiza los pasos privilegiados:

```bash
sudo ./scripts/setup_system_deps.sh
```

Acciones que ejecuta:
1. Habilita arquitectura `i386` (`dpkg --add-architecture i386`) y actualiza índices `apt`.
2. Instala `dynamips`, `vpcs`, `libvirt-daemon-system`, `python3-pyqt6.qtsvg`, `python3-pyqt6.qtwebsockets`, `libc6:i386`, `libssl3t64:i386` y `libgcc-s1:i386`.
3. Crea el enlace `/usr/lib/i386-linux-gnu/libcrypto.so.4 -> libcrypto.so.3` si no existe.
4. Instala `ubridge` en `/usr/local/bin/ubridge` con capacidades de red (`cap_bpf,cap_net_admin,cap_net_raw=ep`).
5. Añade al usuario objetivo a los grupos `kvm` y `libvirt`.

*(Cierra e inicia sesión, o ejecuta `newgrp kvm`, para que tu sesión herede los nuevos grupos antes de abrir GNS3).*

---

## 5. Verificación posterior

```bash
gns3 --version
gns3server --version
ubridge -v
getcap /usr/local/bin/ubridge
dynamips --help | head -n 5
vpcs -v
groups
```

Para comprobar librerías 32-bit en un binario IOU antes de importarlo:

```bash
ldd ~/GNS3/images/IOU/<binario_iou>.bin
```

---

## 6. Buenas prácticas al importar appliances (`.gns3a`)

- **Directorio de staging:** mantén los `.gns3a` de entrada en `~/GNS3/tmp/appliances/` y no dentro de `~/GNS3/appliances/` para evitar errores de copia al mismo archivo en el asistente.
- **Imágenes auxiliares en formato raw:** convierte imágenes auxiliares de configuración tipo `.img` raw (ej. `IOSv_startup_config.img`) a `QCOW2` con `qemu-img convert -f raw -O qcow2` para que el controlador las indexe automáticamente en `~/.config/GNS3/3.0/gns3_controller.db`.
- **Ajuste de `Idle-PC` en Dynamips:** tras arrancar por primera vez un router como `Cisco 7200` hasta el prompt en reposo, calcula un valor `Idle-PC` marcado con `*` desde el menú contextual del nodo para evitar saturación de CPU.

> Para el detalle completo de los problemas encontrados y su análisis de causa raíz, consulta [`hallazgos_y_resolucion.md`](hallazgos_y_resolucion.md).
