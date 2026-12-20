# Caso 02: Inspección de plano de control OSPF sobre Serial HDLC y verificación de `passive-interface`

- **Topología asociada:** [`02-ospf-area-simple`](../../topologias/02-ospf-area-simple/README.md)
- **Herramienta de verificación:** `tshark` (enlaces `R1 s1/1 <-> R2 s1/1` y `R1 Gi0/0 <-> PC1 e0`)
- **Perfil técnico:** Análisis de protocolos L2/L3 y validación de superficie de control OSPF

---

## 1. Objetivo del análisis

Verificar a nivel de paquete dos comportamientos clave del plano de control en [`02-ospf-area-simple`](../../topologias/02-ospf-area-simple/README.md):

1. Que la encapsulación serial **Cisco HDLC** entre `R1` (`Serial1/1`) y `R2` (`Serial1/1`) mantenga keepalives **SLARP** estables y negocie adyacencia OSPFv2 en `area 0` con parámetros consistentes.
2. Cómo detectar con `tshark` cuando una interfaz de acceso (`GigabitEthernet0/0` hacia `PC1`) está filtrando paquetes *Hello* OSPF (`224.0.0.5`) hacia hosts finales antes de aplicar `passive-interface`.

---

## 2. Evidencia en el enlace Serial (`R1 s1/1 <-> R2 s1/1`)

### 2.1. Jerarquía de protocolos observada

```bash
tshark -r R1_Serial11_to_R2_Serial11.pcap -q -z io,phs
```

```text
Protocol Hierarchy Statistics
frame                                    frames:126 bytes:9629
  chdlc                                  frames:126 bytes:9629
    ip                                   frames:60 bytes:5040
      ospf                               frames:60 bytes:5040
    slarp                                frames:56 bytes:1344
    cdp                                  frames:10 bytes:3245
```

En las tramas iniciales se observan los keepalives `SLARP` (con incremento mutuo de secuencia cada ~10 s), `CDP` anunciando `R2 Serial1/1` y los `OSPF Hello` bidireccionales hacia `224.0.0.5`:

```text
    1   0.000000     10.1.4.2 → 224.0.0.5    OSPF 84 Hello Packet
    2   3.061789          N/A → N/A          SLARP 24 Line keepalive, outgoing sequence 277, returned sequence 279
    3   5.102713          N/A → N/A          SLARP 24 Line keepalive, outgoing sequence 280, returned sequence 277
    4   5.295806     10.1.4.1 → 224.0.0.5    OSPF 84 Hello Packet
   13  25.849353          N/A → N/A          CDP 320 Device ID: R2  Port ID: Serial1/1
```

### 2.2. Parámetros OSPF verificados en el encabezado del *Hello*

Al inspeccionar los paquetes `1` (`10.1.4.2`, `R2`) y `4` (`10.1.4.1`, `R1`) con `tshark -V`, ambos extremos coinciden en todos los campos críticos requeridos para adyacencia `FULL`:

* **Encapsulación:** `Cisco HDLC (28)`, IP `TTL: 1`, `DSCP: CS6 (48)`.
* **Versión y Área:** `OSPFv2`, `Area ID: 0.0.0.0 (Backbone)`, `Auth Type: Null (0)`.
* **Router IDs observados:** `192.168.200.1` (`R2`) y `192.168.101.1` (`R1`), reconociéndose mutuamente en el campo `Active Neighbor`.
* **Temporizadores y máscara:** `Network Mask: 255.255.255.252`, `Hello Interval: 10`, `Router Dead Interval: 40`.
* **Tipo de red:** `Designated Router: 0.0.0.0`, `Backup Designated Router: 0.0.0.0` (sin elección DR/BDR en enlace serial punto a punto).

---

## 3. Detección de fuga de *Hello* en LAN antes de `passive-interface`

En una captura previa sobre el enlace de acceso hacia `PC1` (`PC1_Ethernet0_to_R1_GigabitEthernet00.pcap`), antes de finalizar la configuración de [`R1.cfg`](../../topologias/02-ospf-area-simple/configs/R1.cfg), `tshark` detectó **21 paquetes OSPF Hello** enviados hacia la LAN de usuario:

```bash
tshark -r PC1_Ethernet0_to_R1_GigabitEthernet00.pcap -Y "ospf" | wc -l
# Salida observada antes del endurecimiento: 21
```

```text
    1   0.000000 192.168.101.1 → 224.0.0.5    OSPF 90 Hello Packet
    3   9.477144 192.168.101.1 → 224.0.0.5    OSPF 90 Hello Packet
    5  18.712039 192.168.101.1 → 224.0.0.5    OSPF 90 Hello Packet
```

### Por qué importa en redes y ciberseguridad

Dejar interfaces de acceso enviando *Hellos* OSPF hacia segmentos de usuarios:
1. Consume ancho de banda y expone información de topología (`Area ID`, `Router ID`, temporizadores y tipo de autenticación).
2. Permite que un host no autorizado en la LAN intente inyectar adyacencias o rutas falsas si no existe autenticación ni `passive-interface`.

### Mitigación aplicada y verificación

Se aplicó `passive-interface` en todas las interfaces de acceso (`GigabitEthernet0/0` en `R1`, `R2` y `CiscoIOSv-1`; `Ethernet0/0` en `IOU1`) dentro de `router ospf 10`. Tras el cambio, un filtro `tshark -Y "ospf"` sobre el enlace de acceso debe devolver `0` paquetes mientras las tablas de rutas siguen anunciando las subredes `/24` hacia el núcleo OSPF.
