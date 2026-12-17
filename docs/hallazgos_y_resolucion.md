# Hallazgos técnicos, incidencias y resoluciones en GNS3 3.0.6

Registro de ingeniería sobre incidencias reales detectadas al desplegar **GNS3 `3.0.6`** en Linux (Debian / Kali Rolling) e implementar laboratorios de red con **Dynamips**, **QEMU/KVM**, **IOU** y **NAT/PAT**, incluyendo el análisis de causa raíz en el código fuente de GNS3 y la resolución aplicada.

---

## 1. Incidencias de entorno y dependencias en Linux

| Incidencia | Impacto | Causa raíz | Resolución aplicada |
|---|---|---|---|
| **Faltaban submódulos de `PyQt6`** | `gns3` fallaba al iniciar con `Please install the PyQt6.QtSvg module`. | `gns3/qt/__init__.py` requiere explícitamente `PyQt6.QtSvg`, `PyQt6.QtSvgWidgets` y `PyQt6.QtWebSockets`, empaquetados aparte en Debian/Kali. | Instalación de `python3-pyqt6.qtsvg` y `python3-pyqt6.qtwebsockets` junto al `venv` con `--system-site-packages`. |
| **Binarios IOU 32-bit vs OpenSSL 3** | Los ejecutables IOU (`ELF 32-bit LSB, i386`) no resolvían `libcrypto.so.4`. | Sistemas actuales sin arquitectura `i386` habilitada ni `libcrypto.so.4` (OpenSSL 3 provee `libcrypto.so.3` vía `libssl3t64:i386`). | Habilitar `i386`, instalar `libc6:i386`, `libssl3t64:i386` y `libgcc-s1:i386`, y crear el symlink `/usr/lib/i386-linux-gnu/libcrypto.so.4 -> libcrypto.so.3`. |
| **`iouyap` obsoleto en GNS3 `3.0.6`** | Evita compilar herramientas heredadas (`iouyap`, `bison`). | Al inspeccionar `gns3server/compute/iou/iou_vm.py` se comprobó que GNS3 `3.0.6` usa `ubridge` (`iol_bridge`) para enlazar instancias IOU. | Compilar e instalar únicamente `ubridge` en `/usr/local/bin/ubridge` con `setcap cap_bpf,cap_net_admin,cap_net_raw=ep`. |
| **Permisos de KVM y `libvirt`** | Error de acceso a `/dev/kvm` o fallo al iniciar redes `libvirt`. | El usuario estándar no pertenecía a los grupos `kvm` y `libvirt`. | `usermod -aG kvm,libvirt <usuario>` y reinicio de sesión. |

---

## 2. Incidencias al importar appliances (`.gns3a`) e imágenes

### 2.1. Error `'...gns3a' and '...gns3a' are the same file`
- **Causa:** en `gns3/dialogs/appliance_wizard.py`, al importar un `.gns3a`, el asistente copia el archivo seleccionado hacia `appliances_dir` (`~/GNS3/appliances/`). Si el usuario lo abre directamente desde ese mismo directorio, `shutil.copy` lanza un error al coincidir origen y destino.
- **Solución:** utilizar un directorio temporal independiente (`~/GNS3/tmp/appliances/`) como origen de importación.

### 2.2. Error `File ... with checksum ... not found` en templates `.gns3a`
- **Causa:** las plantillas oficiales `.gns3a` solo enumeran un subconjunto reciente de versiones y checksums MD5, rechazando imágenes legítimas de versiones anteriores disponibles en el laboratorio.
- **Solución:** registrar la definición exacta (`filename`, `filesize`, `md5sum`) en una copia de trabajo dentro de `~/GNS3/tmp/appliances/` y validarla con `gns3.registry.appliance.Appliance` antes de importar en la GUI.

### 2.3. Error `Image 'IOSv_startup_config.img' could not be found in the controller database`
- **Causa raíz (doble comportamiento en GNS3 `3.0.6`):**
  1. `IOSv_startup_config.img` viene en formato raw (`DOS/MBR boot sector`). En `gns3server/utils/images.py`, la función `check_valid_image_header(..., allow_raw_image=False)` invocada por el escáner automático (`tasks.py`) solo acepta cabeceras `QCOW2`, `VMDK` o `ELF`, omitiendo su registro en `gns3_controller.db`.
  2. En `gns3/dialogs/appliance_wizard.py`, `_uploadImages()` retorna `True` anticipadamente si detecta que la primera imagen (`hda`) ya existe en el servidor local, interrumpiendo el bucle sin intentar subir la segunda imagen (`hdb_disk_image`).
- **Solución:** convertir el disco auxiliar raw a `QCOW2`:
  ```bash
  qemu-img convert -f raw -O qcow2 IOSv_startup_config.img IOSv_startup_config.qcow2
  ```
  Con cabecera `QCOW2`, el controlador lo autodescubre e indexa de inmediato, permitiendo completar la importación de `Cisco IOSv`.

---

## 3. Comportamiento de emulación (Dynamips, QEMU e IOU)

### 3.1. Cálculo de `Idle-PC` en `Cisco 7200` (Dynamips)
- **Hallazgo:** tras importar la imagen, `idlepc` puede quedar vacío, provocando uso elevado de CPU al emular el bucle de espera de IOS. En la pestaña **Advanced** de la plantilla, `Idle-PC` es solo un campo de texto manual.
- **Procedimiento:**
  1. Arrancar el nodo en el proyecto y esperar en consola a que finalice el arranque hasta quedar en reposo (`R1>` / `R1#`).
  2. Hacer **clic derecho sobre el nodo en ejecución → `Idle-PC`** y seleccionar un candidato marcado con `*`.
  3. Confirmar que el valor hexadecimal quede guardado en la plantilla.

### 3.2. Bloqueo al ejecutar `reload` desde consola IOS en Dynamips
- **Hallazgo:** al ejecutar `reload` dentro de la consola IOS de un router emulado en Dynamips, el sistema emite `%SYS-5-RELOAD` y queda detenido indefinidamente en `ROM: reload requested...` (a diferencia de nodos QEMU como `IOSv`/`IOSvL2`). Asimismo, `reboot` no es un comando válido de IOS y dispara búsqueda DNS (`Translating "reboot"`).
- **Causa:** Dynamips emula el procesador MIPS cargando la imagen en memoria sin una ROMMON completa ni circuito físico de reset.
- **Procedimiento correcto:** guardar la configuración (`write memory`) y reiniciar la instancia desde GNS3 (**Stop → Start** o botón **Reload** de la interfaz). *(Avisos iniciales como `% Crashinfo may not be recovered at bootflash:crashinfo` o `%IFMGR-7-NO_IFINDEX_FILE` son normales en Dynamips).*

### 3.3. Primer arranque de `IOSvL2` y consola IOU sin licencia
- **IOSvL2 (`%Software-forced reload`):** en el primer arranque sin `flash:/nvram` inicializado en disco, puede producirse un fallo de integridad de memoria (`validblock_diagnose`) seguido de reinicio automático mientras se crea el almacenamiento inicial.
- **IOU (`IOS On Unix`):** si el binario arranca en bucle imprimiendo el banner confidencial de IOU o rechaza el inicio, verificar que exista el archivo `~/.iourc` con licencia válida para el hostname local y que todas las dependencias 32-bit resuelvan con `ldd`.

---

## 4. Hallazgos de red, Wireshark y NAT/PAT en laboratorio

### 4.1. Fallo de puenteo directo `Cloud` sobre interfaz Wi-Fi (`managed`)
- **Hallazgo:** al conectar la interfaz WAN de un router virtual directamente a un nodo `Cloud` enlazado a una interfaz Wi-Fi en modo estación (`managed`), el router enviaba tramas `DHCP Discover` (`0.0.0.0 -> 255.255.255.255`) visibles en Wireshark sin recibir ningún `DHCP Offer`.
- **Causas raíz:**
  1. **Limitación L2 de IEEE 802.11:** una tarjeta Wi-Fi en modo `managed` asociada a un AP no realiza *bridging* transparente para tramas con MAC origen distinta a la de la propia interfaz inalámbrica.
  2. **Solapamiento de subredes y falta de ruta de retorno:** si la LAN interna del laboratorio comparte segmento (`192.168.1.0/24`) con la red física y el router doméstico no conoce las subredes detrás del router virtual, no hay retorno para el tráfico.
- **Resolución:** sustituir `Cloud` sobre Wi-Fi por el nodo integrado **`NAT`** de GNS3 (`gns3server/compute/builtin/nodes/nat.py`), respaldado por `virbr0` (`192.168.122.1/24` de `libvirt`), aplicando **PAT (NAT Overload)** en el router.

### 4.2. Sintaxis `ip nat source` (NVI) vs `ip nat inside source` (NAT clásico)
- **Hallazgo:** al configurar `ip nat inside` / `ip nat outside` en las interfaces y aplicar por error `ip nat source list 10 interface g3/0 overload` (sin la palabra clave `inside`), IOS acepta el comando (sintaxis *NAT Virtual Interface*, `NVI0`), pero no traduce tráfico porque las interfaces no usan `ip nat enable`.
- **Resolución:** mantener coherencia con NAT clásico:
  ```ios
  ip nat inside source list 10 interface GigabitEthernet3/0 overload
  ```

### 4.3. Tráfico originado en el router vs tráfico desde las LANs
- **Hallazgo:** con NAT clásico (`inside`/`outside`), un `ping` originado desde el propio router especificando una IP origen de interfaz `inside` no se traduce y falla, mientras que el tráfico generado desde los clientes (`VPCS`) entra por la interfaz `inside`, genera entradas en `show ip nat translations` y sale a Internet con normalidad.
- **Causa:** en NAT clásico de Cisco IOS, el tráfico generado localmente en el router no atraviesa la interfaz `ip nat inside` en el flujo de entrada antes de enrutarse.

### 4.4. Capturas Wireshark por *pipe* y persistencia de configuraciones
- **Capturas en vivo:** reiniciar o detener abruptamente la captura por *pipe* entre GNS3/`ubridge` y Wireshark puede generar errores de cabecera corrupta (`neither a supported pcap nor pcapng format`); basta con detener la captura desde GNS3 antes de cerrar Wireshark.
- **Persistencia:** GNS3 guarda automáticamente la topología (`.gns3`), pero la configuración dentro de los dispositivos debe guardarse manualmente antes de apagar nodos (`write memory` en IOS y `save` en cada `VPCS`).
