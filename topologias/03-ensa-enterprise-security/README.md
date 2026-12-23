# Laboratorio 03: Topología integradora CCNA 3 (ENSA) endurecida + servicios Debian

- **Archivo de proyecto:** [`03-ensa-enterprise-security.gns3`](03-ensa-enterprise-security.gns3)
- **Versión de GNS3:** `3.0.6`
- **Enfoque:** Adaptación de la evaluación práctica **CCNAv7 ENSA (`Ocisc LLC`)** a GNS3 multi-motor (`Dynamips`, `QEMU IOSv`, `QEMU IOSvL2`, `Docker Debian Headless` y `VPCS`), **endurecida** con cifrado de contraseñas, **SSHv2 exclusivo**, `login block-for`, **ACLs con registro (`log`)**, **Syslog centralizado**, **NTP**, **SNMPv3** y seguridad L2 (`Port-Security` / `BPDU Guard`).

---

## 1. Topología lógica

```mermaid
flowchart TB
    INET["Internet-Server (203.0.113.100/24)"] -->|"e0 --- Gi0/1 (.1)"| ISP["ISP-Edge (IOSv)"]
    ISP -->|"Gi0/0 (.114) --- Gi2/0 (.113) (192.0.2.112/29)"| BD1["BD-1 (c7200) RID 9.9.9.9 / DR"]
    BD1 -->|"Gi0/0 (.17)"| SW["SW-CORE (IOSvL2) VLAN 10/11/22"]
    SW -->|"Gi0/1 --- Gi0/1 (.18)"| BD2["BD-2 (IOSv) RID 8.8.8.8"]
    SW -->|"Gi0/2 --- Gi0/1 (.19)"| BD3["BD-3 (IOSv) RID 7.7.7.7"]

    BD2 -->|"Gi0/0 (.1) --- Gi0/3 (VLAN 11)"| SW
    SW -->|"Gi1/0 (Port-Sec)"| PC1["PC-1 (192.168.11.11/24)"]
    SW -->|"Gi1/1 (Port-Sec)"| INT["Internal-Server (192.168.11.100/24)"]

    BD3 -->|"Gi0/0 (.1) --- Gi1/2 (VLAN 22)"| SW
    SW -->|"Gi1/3 (Port-Sec)"| PC2["PC-2 (192.168.22.22/24)"]

    BD1 -->|"s1/0 (.237) --- s1/2 (.238) (Timers 20/80)"| PP1["PP-1 (c7200) 10.255.0.1"]
    PP1 -->|"s1/1 (.241) --- s1/1 (.242) (Cost 50)"| PP2["PP-2 (c7200) 10.255.0.2"]
    PP1 -->|"s1/0 (.249) --- s1/0 (.250)"| PP3["PP-3 (c7200) 10.255.0.3"]
    PP2 -->|"s1/0 (.245) --- s1/1 (.246)"| PP3

    PP2 -->|"Gi0/0 (.1) --- eth0 (.14)"| ADM["Admin-Server (Debian Headless) 192.168.33.14/28"]
    PP3 -->|"Gi0/0 (.1) (ACL 101)"| PC3["PC-3 (192.168.44.44/24)"]
    PP3 -->|"Gi2/0 (.1)"| LAP["Laptop (192.168.55.55/24)"]
```

---

## 2. Inventario de nodos y direccionamiento

| Nodo | Motor / Imagen | Interfaces clave | Dirección IP / Rol | Config legible |
|---|---|---|---|---|
| `BD-1` | `dynamips` (`c7200-adventerprisek9-mz.152-4.M7.bin`) | `Gi0/0`, `s1/0`, `Gi2/0` | `10.10.1.17/29`, `10.10.0.237/30`, `192.0.2.113/29` (Borde NAT/PAT, DR) | [`configs/BD-1.cfg`](configs/BD-1.cfg) |
| `BD-2` | `qemu` (`Cisco IOSv 15.6(1)T`) | `Gi0/0`, `Gi0/1` | `192.168.11.1/24` (LAN 1), `10.10.1.18/29` | [`configs/BD-2.cfg`](configs/BD-2.cfg) |
| `BD-3` | `qemu` (`Cisco IOSv 15.6(1)T`) | `Gi0/0`, `Gi0/1` | `192.168.22.1/24` (LAN 2), `10.10.1.19/29` (ACL 10 in) | [`configs/BD-3.cfg`](configs/BD-3.cfg) |
| `SW-CORE` | `qemu` (`Cisco IOSvL2 High Iron`) | `Gi0/0`–`Gi1/3`, `Vlan11` | `192.168.11.2/24` (GW `.1`), VLANs `10/11/22/99`, Port-Security | [`configs/SW-CORE.cfg`](configs/SW-CORE.cfg) |
| `PP-1` | `dynamips` (`c7200`) | `Lo0`, `Gi0/0`, `s1/0`–`s1/2` | `10.255.0.1/32`, `192.168.66.1/30`, enlaces `10.10.0.236/240/248` | [`configs/PP-1.cfg`](configs/PP-1.cfg) |
| `PP-2` | `dynamips` (`c7200`) | `Lo0`, `Gi0/0`, `s1/0`–`s1/1` | `10.255.0.2/32`, `192.168.33.1/28` (Red Admin) | [`configs/PP-2.cfg`](configs/PP-2.cfg) |
| `PP-3` | `dynamips` (`c7200`) | `Lo0`, `Gi0/0`, `Gi2/0`, `s1/0`–`s1/1` | `10.255.0.3/32`, `192.168.44.1/24` (ACL 101 in), `192.168.55.1/24` | [`configs/PP-3.cfg`](configs/PP-3.cfg) |
| `ISP-Edge` | `qemu` (`Cisco IOSv 15.6(1)T`) | `Gi0/0`, `Gi0/1` | `192.0.2.114/29`, `203.0.113.1/24` (Simulación ISP aislado) | [`configs/ISP-Edge.cfg`](configs/ISP-Edge.cfg) |
| `Admin-Server` | `docker` (`debian:bookworm-slim`) | `eth0` | `192.168.33.14/28` (Syslog UDP/514, NTP, gestión SSH) | [`configs/admin-server-setup.sh`](configs/admin-server-setup.sh) |
| `Internal-Server` | `vpcs` | `Ethernet0` | `192.168.11.100/24` (Static NAT -> `192.0.2.115`) | [`configs/Internal-Server.vpc`](configs/Internal-Server.vpc) |
| `Internet-Server` | `vpcs` | `Ethernet0` | `203.0.113.100/24` (GW `.1`) | [`configs/Internet-Server.vpc`](configs/Internet-Server.vpc) |
| `PC-1` | `vpcs` | `Ethernet0` | `192.168.11.11/24` (GW `.1`) | [`configs/PC-1.vpc`](configs/PC-1.vpc) |
| `PC-2` | `vpcs` | `Ethernet0` | `192.168.22.22/24` (GW `.1`) | [`configs/PC-2.vpc`](configs/PC-2.vpc) |
| `PC-3` | `vpcs` | `Ethernet0` | `192.168.44.44/24` (GW `.1`) | [`configs/PC-3.vpc`](configs/PC-3.vpc) |
| `Laptop` | `vpcs` | `Ethernet0` | `192.168.55.55/24` (GW `.1`) | [`configs/Laptop.vpc`](configs/Laptop.vpc) |

---

## 3. Cobertura técnica y endurecimiento aplicado

### 3.1. Núcleo ENSA (OSPFv2 + NAT/PAT + ACLs)
- **OSPFv2 (`router ospf 10`, `area 0`):**
  - `router-id` explícitos en multiacceso (`9.9.9.9` en `BD-1`, `8.8.8.8` en `BD-2`, `7.7.7.7` en `BD-3`) y `Loopback0` (`10.255.0.1`–`.3`) en `PP-1`–`PP-3`.
  - Elección determinista de DR en `BD-1` mediante `ip ospf priority 255` en `Gi0/0`.
  - Ruta por defecto estática en `BD-1` (`ip route 0.0.0.0 0.0.0.0 192.0.2.114`) propagada con `default-information originate`.
  - Personalización de métricas y temporizadores: `auto-cost reference-bandwidth 10000` (Gigabit=10, FastEthernet=100), `ip ospf cost 50` en `PP-1 Serial1/1` y timers `hello 20` / `dead 80` entre `BD-1` (`s1/0`) y `PP-1` (`s1/2`).
  - `passive-interface` en todas las interfaces de acceso LAN y hacia `ISP-Edge`.
- **NAT estático y PAT dinámico (`BD-1`):**
  - Static NAT: `ip nat inside source static 192.168.11.100 192.0.2.115`.
  - Dynamic PAT Overload: `POOL-1` (`192.0.2.116`–`192.0.2.118/29`) con `access-list 1 permit 192.168.0.0 0.0.255.255`.
- **Control de tráfico (ACLs con `log`):**
  - `VTY-BLOCK` (estándar nombrada): permite gestión únicamente desde `192.168.0.0/16` y registra cualquier rechazo explícito (`deny any log`).
  - `ACL 10` (en `BD-3 Gi0/1 in`): bloquea acceso de `LAN 1` (`192.168.11.0/24`) hacia `LAN 2` registrando coincidencias (`log`).
  - `ACL 101` (en `PP-3 Gi0/0 in`): bloquea tráfico TCP `80`/`443` desde `LAN 4` (`192.168.44.0/24`) hacia `Admin-Server` (`192.168.33.14`), permitiendo el resto del tráfico.

### 3.2. Endurecimiento de seguridad añadido (Hardening)
- **Protección de credenciales:** `service password-encryption`, `enable secret` y usuario local `netadmin` con `secret` cifrados en IOS.
- **Gestión remota exclusiva por SSHv2:** `ip domain name ocisc.lab`, `ip ssh version 2`, `login local`, `exec-timeout 5 0` y **`transport input ssh`** en `line vty 0 4` (Telnet bloqueado) + `login block-for 120 attempts 3 within 60`.
- **Reducción de superficie de ataque:** `no ip http server`, `no ip http secure-server`, `no cdp run` en borde WAN (`BD-1` e `ISP-Edge`) y puertos no utilizados en `SW-CORE` aislados en `VLAN 99` (`BLACKHOLE-UNUSED`) en estado `shutdown`.
- **Seguridad L2 en `SW-CORE`:** `spanning-tree mode rapid-pvst`, `portfast` + `bpduguard enable` y `switchport port-security` (máximo 2 MACs, `violation restrict`) en puertos de acceso.
- **Visibilidad y tiempo sincronizado:** `logging trap informational` hacia `Admin-Server` (`192.168.33.14`), `ntp server 192.168.33.14` y `snmp-server group SOC-RO v3 priv`.

### 3.3. Credenciales de laboratorio (`solo entorno aislado`)

| Ámbito | Usuario | Secreto / Contraseña | Notas |
|---|---|---|---|
| **SSHv2 (`netadmin`)** | `netadmin` | `OciscLab2026` | Privilegio 15 (`login local`, solo desde `192.168.0.0/16` vía `VTY-BLOCK`) |
| **Modo privilegiado (`enable`)** | — | `OciscLab2026` | Configurado como `enable secret` en los 8 nodos IOS |
| **SNMPv3 (`SOC-RO`)** | *(grupo)* `SOC-RO` | *(v3 `priv`)* | Grupo definido; añadir usuario SNMPv3 local si se conecta un poller |

---

## 4. Despliegue inicial y checklist de verificación en GNS3

> [!NOTE]
> Las configuraciones están listas para auditoría estática (`network-lint` en **0 errores**) y para cargarse en GNS3. Para que el contenedor Docker `Admin-Server` (`debian:bookworm-slim`) arranque sin error `No busybox executable could be found`, el host Linux debe tener instalado el paquete **`busybox-static`**.

1. **Generar las llaves RSA en cada equipo IOS** (los módulos RSA se guardan en NVRAM/flash y no forman parte de la config exportada; en nodos `QEMU` aplicar además la config de `configs/`):
   ```ios
   configure terminal
   crypto key generate rsa modulus 2048
   end
   write memory
   ```
2. **Arrancar `Admin-Server` (`Debian Headless`)** y aplicar [`configs/admin-server-setup.sh`](configs/admin-server-setup.sh) para fijar `192.168.33.14/28` y habilitar escucha Syslog UDP/514.
3. **Validar plano de control OSPF:**
   - `show ip ospf neighbor` en `BD-1`, `BD-2`, `BD-3` (confirmar `BD-1` como `DR` en `10.10.1.16/29` y adyacencia `FULL` con `PP-1` usando timers `20/80`).
   - `show ip route ospf` en `PP-3` (confirmar `O*E2 0.0.0.0/0` y preferencia por ruta de menor costo).
4. **Validar NAT/PAT y ACLs:**
   - Ping desde `PC-1` hacia `203.0.113.100` y revisar `show ip nat translations` en `BD-1`.
   - Ping desde `PC-1` hacia `PC-2` (debe fallar por `ACL 10` en `BD-3`, generando evento Syslog).
   - Prueba TCP puerto `80` desde `PC-3` hacia `192.168.33.14` (debe fallar por `ACL 101` en `PP-3`, generando evento Syslog).
   - Prueba `ssh -l netadmin 10.10.1.17` desde `Admin-Server` (permitido por `VTY-BLOCK`) frente a intento desde `203.0.113.100` (denegado).
