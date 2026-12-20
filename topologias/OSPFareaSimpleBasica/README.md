# Laboratorio: OSPF básico de área única (Área 0) multi-plataforma

- **Archivo de proyecto:** [`OSPF2basico.gns3`](OSPF2basico.gns3)
- **ID del proyecto GNS3:** `e94ee88d-2052-4760-8cb9-907aa4e4a8df`
- **Versión de GNS3:** `3.0.6`
- **Alcance:** Enrutamiento dinámico OSPFv2 en **área única (`area 0`)** con direccionamiento estático en endpoints. *(La configuración manual de `router-id` y el servicio DHCP quedan fuera del alcance de este laboratorio base).*

---

## 1. Topología lógica

![Diagrama de red OSPF área 0](Diagrama%20de%20red.png)

```text
  [PC1] (.10) e0 ─── g0/0 (.1) [R1] (.1) s1/1 ══════ s1/1 (.2) [R2] (.1) g0/0 ─── e0/0 [IOU2] e0/1 ─── e0 (.10) [PC4]
  192.168.101.0/24           (c7200)     10.1.4.0/30         (c7200)        192.168.200.0/24 (Vlan1: .2)
                              │   │
                        (.1) s1/0  g2/0 (.2)
                              │       │
                   10.2.3.0/30│       │10.1.2.0/30 (P2P)
                              │       │
                        (.2) s4/0  Gi0/1 (.1)
                            [IOU1]  [CiscoIOSv-1]
                           (IOU L3)   (IOSv QEMU)
                            e0/0       Gi0/0
                            (.1)       (.1)
                              │           │
                       (.10) e0        e0 (.10)
                            [PC2]      [PC3]
                   192.168.102.0/24  192.168.100.0/24
```

---

## 2. Inventario de nodos y direccionamiento

| Nodo | Motor / Imagen | Interfaz | Rol / Segmento | Dirección IP | Config guardada |
|---|---|---|---|---|---|
| `R1` | `dynamips` (`c7200-adventerprisek9-mz.152-4.M7.bin`) | `GigabitEthernet0/0` | LAN `PC1` (`passive-interface`) | `192.168.101.1/24` | [`i1_startup-config.cfg`](project-files/dynamips/a3fc16d8-e4c6-4a74-8a74-0ad957f11e78/configs/i1_startup-config.cfg) |
| `R1` | `dynamips` | `Serial1/0` | Enlace WAN hacia `IOU1` (`s4/0`) | `10.2.3.1/30` | [`i1_startup-config.cfg`](project-files/dynamips/a3fc16d8-e4c6-4a74-8a74-0ad957f11e78/configs/i1_startup-config.cfg) |
| `R1` | `dynamips` | `Serial1/1` | Enlace WAN hacia `R2` (`s1/1`) | `10.1.4.1/30` | [`i1_startup-config.cfg`](project-files/dynamips/a3fc16d8-e4c6-4a74-8a74-0ad957f11e78/configs/i1_startup-config.cfg) |
| `R1` | `dynamips` | `GigabitEthernet2/0` | Enlace P2P hacia `CiscoIOSv-1` (`Gi0/1`) | `10.1.2.2/30` | [`i1_startup-config.cfg`](project-files/dynamips/a3fc16d8-e4c6-4a74-8a74-0ad957f11e78/configs/i1_startup-config.cfg) |
| `R2` | `dynamips` (`c7200-adventerprisek9-mz.152-4.M7.bin`) | `GigabitEthernet0/0` | LAN `PC4` / `IOU2` (`passive-interface`) | `192.168.200.1/24` | [`i2_startup-config.cfg`](project-files/dynamips/769164e1-f686-4aca-8768-b7f05f1ecab3/configs/i2_startup-config.cfg) |
| `R2` | `dynamips` | `Serial1/1` | Enlace WAN hacia `R1` (`s1/1`) | `10.1.4.2/30` | [`i2_startup-config.cfg`](project-files/dynamips/769164e1-f686-4aca-8768-b7f05f1ecab3/configs/i2_startup-config.cfg) |
| `CiscoIOSv-1` | `qemu` (`vios-adventerprisek9-m.vmdk.SPA.156-1.T`) | `GigabitEthernet0/0` | LAN `PC3` (`passive-interface`) | `192.168.100.1/24` | [`CiscoIOSv-1.cfg`](configs/CiscoIOSv-1.cfg) |
| `CiscoIOSv-1` | `qemu` | `GigabitEthernet0/1` | Enlace P2P hacia `R1` (`g2/0`) | `10.1.2.1/30` | [`CiscoIOSv-1.cfg`](configs/CiscoIOSv-1.cfg) |
| `IOU1` | `iou` (`i86bi-linux-l3-jk9s-15.0.1.bin`) | `Ethernet0/0` | LAN `PC2` (`passive-interface`) | `192.168.102.1/24` | [`startup-config.cfg`](project-files/iou/31245633-6489-4119-a188-f9c770935367/startup-config.cfg) |
| `IOU1` | `iou` | `Serial4/0` | Enlace WAN hacia `R1` (`s1/0`) | `10.2.3.2/30` | [`startup-config.cfg`](project-files/iou/31245633-6489-4119-a188-f9c770935367/startup-config.cfg) |
| `IOU2` | `iou` (`i86bi-linux-l2-adventerprisek9-15.1a.bin`) | `Ethernet0/0`, `Ethernet0/1`, `Vlan1` | Switch L2 acceso (`R2` ↔ `PC4`) | `192.168.200.2/24` (GW `.1`) | [`startup-config.cfg`](project-files/iou/dad8d9b9-1681-40d7-bd53-ff30199e73f8/startup-config.cfg) |
| `PC1` | `vpcs` | `Ethernet0` | Host LAN 1 | `192.168.101.10/24` (GW `.1`) | [`startup.vpc`](project-files/vpcs/e05b9ece-8c9a-4412-a92b-e01d7ec6ace0/startup.vpc) |
| `PC2` | `vpcs` | `Ethernet0` | Host LAN 2 | `192.168.102.10/24` (GW `.1`) | [`startup.vpc`](project-files/vpcs/7e6b5ba9-3581-4b7d-804a-94c587c7b4d2/startup.vpc) |
| `PC3` | `vpcs` | `Ethernet0` | Host LAN 3 | `192.168.100.10/24` (GW `.1`) | [`startup.vpc`](project-files/vpcs/65ad8415-f526-4205-bf72-932b1f770275/startup.vpc) |
| `PC4` | `vpcs` | `Ethernet0` | Host LAN 4 | `192.168.200.10/24` (GW `.1`) | [`startup.vpc`](project-files/vpcs/3e8ec14e-078d-443f-8d43-dee1638caa33/startup.vpc) |

---

## 3. Configuración aplicada

### 3.1. OSPFv2 (`router ospf 10`, `area 0`)
- **Proceso unificado:** `router ospf 10` en `R1`, `R2`, `CiscoIOSv-1` e `IOU1`, anunciando las subredes `/30` de tránsito y `/24` de acceso en `area 0`.
- **Interfaces LAN pasivas (`passive-interface`):** activado en las interfaces de acceso (`GigabitEthernet0/0` en `R1`, `R2` y `CiscoIOSv-1`; `Ethernet0/0` en `IOU1`) para evitar el envío innecesario de paquetes *Hello* OSPF hacia los hosts finales y el switch.
- **Enlace Ethernet punto a punto (`10.1.2.0/30`):** configurado `ip ospf network point-to-point` en `R1` (`GigabitEthernet2/0`) y `CiscoIOSv-1` (`GigabitEthernet0/1`) para omitir la elección de DR/BDR y agilizar la adyacencia.

### 3.2. Capa 2 y gestión en `IOU2`
- **`Vlan1` activa:** dirección `192.168.200.2/24` con `ip default-gateway 192.168.200.1`.
- **Coincidencia de dúplex en puertos activos (`Ethernet0/0`, `Ethernet0/1`):** el enlace entre `R2` (`GigabitEthernet0/0`, `Full Duplex`) e `IOU2` (`Ethernet0/0`, por defecto `duplex auto`) generaba avisos `%CDP-4-DUPLEX_MISMATCH` porque los puertos virtuales `Ethernet` de IOU L2 no realizan autonegociación física IEEE 802.3. Se ajustó la configuración de dúplex en `IOU2` y se mantiene `no cdp log mismatch duplex` en los routers de la topología.

---

## 4. Verificación realizada

1. **Adyacencias OSPF en `R1` (`show ip ospf neighbor`):**

   ```text
   Neighbor ID     Pri   State           Dead Time   Address         Interface
   192.168.102.1     0   FULL/  -        00:00:37    10.2.3.2        Serial1/0
   192.168.200.1     0   FULL/  -        00:00:37    10.1.4.2        Serial1/1
   10.1.2.1          0   FULL/  -        00:00:39    10.1.2.1        GigabitEthernet2/0
   ```

2. **Tabla de rutas aprendidas por OSPF en `R1` (`show ip route ospf`):**

   ```text
   O     192.168.100.0/24 [110/2] via 10.1.2.1, 00:05:26, GigabitEthernet2/0
   O     192.168.102.0/24 [110/74] via 10.2.3.2, 00:30:55, Serial1/0
   O     192.168.200.0/24 [110/65] via 10.1.4.2, 00:30:45, Serial1/1
   ```

---

## 5. Notas operativas y de restauración

- **Restauración de `CiscoIOSv-1`:** el directorio `project-files/qemu/` está excluido del repositorio mediante [`.gitignore`](../../.gitignore) para evitar subir discos `.qcow2`. Al importar o abrir el proyecto en otro equipo, arrancar `CiscoIOSv-1` y aplicar el respaldo en texto plano [`configs/CiscoIOSv-1.cfg`](configs/CiscoIOSv-1.cfg) (asegurando `no shutdown` en `Gi0/0` y `Gi0/1`, ya que las interfaces de `IOSv` inician apagadas por defecto) seguido de `write memory`.
- **Requisitos de plataformas en Linux:**
  - **IOU (`IOU1`, `IOU2`):** requiere dependencias `i386`, `ubridge` y un archivo local `~/.iourc` válido (no incluido en el repositorio por cumplimiento).
  - **QEMU/KVM (`CiscoIOSv-1`):** requiere acceso a `/dev/kvm`.
  - **Dynamips (`R1`, `R2`):** usar `Idle-PC` calibrado y reiniciar nodos desde la interfaz de GNS3 (`Stop` → `Start`) en lugar de `reload` en consola.
