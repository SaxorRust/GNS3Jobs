# Laboratorio 01: Conectividad básica y salida a Internet con NAT/PAT

- **Archivo de proyecto:** [`01-conectividad-pat.gns3`](01-conectividad-pat.gns3)
- **ID del proyecto GNS3:** `457d4f7c-5fa6-44d4-a028-b9c2b64c0324`
- **Versión de GNS3:** `3.0.6`
- **Alcance:** Enrutamiento básico con servidor DHCP local en router Cisco `7200` y traducción PAT (*NAT Overload*) hacia el nodo integrado `NAT` (`virbr0`).

---

## 1. Topología lógica

```mermaid
flowchart LR
    PC2["PC2 (VPCS) - DHCP"] -->|"e0 --- Gi0/0 (192.168.0.0/24)"| R1["R1 (Cisco 7200 / Dynamips)"]
    PC1["PC1 (VPCS) - DHCP"] -->|"e0 --- Gi2/0 (192.168.1.0/24)"| R1
    R1 -->|"Gi3/0 (DHCP / NAT outside) --- nat0"| NAT1["NAT1 (virbr0: 192.168.122.1/24)"]
    NAT1 -->|"Host Linux"| INET["Internet"]
```

---

## 2. Inventario de nodos y direccionamiento

| Nodo | Motor / Imagen | Interfaz | Rol / Red | Dirección IP | Config legible | Config interna GNS3 |
|---|---|---|---|---|---|---|
| `R1` | `dynamips` (`c7200-adventerprisek9-mz.152-4.M7.bin`) | `GigabitEthernet0/0` | LAN 1 (`ip nat inside`) | `192.168.0.254/24` | [`configs/R1.cfg`](configs/R1.cfg) | [`i1_startup-config.cfg`](project-files/dynamips/99008bb9-e421-4ab4-9817-e37ea1da8bda/configs/i1_startup-config.cfg) |
| `R1` | `dynamips` | `GigabitEthernet2/0` | LAN 2 (`ip nat inside`) | `192.168.1.254/24` | [`configs/R1.cfg`](configs/R1.cfg) | [`i1_startup-config.cfg`](project-files/dynamips/99008bb9-e421-4ab4-9817-e37ea1da8bda/configs/i1_startup-config.cfg) |
| `R1` | `dynamips` | `GigabitEthernet3/0` | WAN hacia `NAT1` (`ip nat outside`) | DHCP (`192.168.122.13/24` en pruebas) | [`configs/R1.cfg`](configs/R1.cfg) | [`i1_startup-config.cfg`](project-files/dynamips/99008bb9-e421-4ab4-9817-e37ea1da8bda/configs/i1_startup-config.cfg) |
| `PC2` | `vpcs` | `Ethernet0` | Cliente DHCP (`Lan1`) | DHCP (`192.168.0.0/24`) | [`configs/PC2.vpc`](configs/PC2.vpc) | [`startup.vpc`](project-files/vpcs/fbb3237e-5c89-442e-8175-26be5a7fdedb/startup.vpc) |
| `PC1` | `vpcs` | `Ethernet0` | Cliente DHCP (`LAN2`) | DHCP (`192.168.1.0/24`, ej. `192.168.1.2`) | [`configs/PC1.vpc`](configs/PC1.vpc) | [`startup.vpc`](project-files/vpcs/7e018936-aab6-4e9d-82c1-f18985b13705/startup.vpc) |
| `NAT1` | `nat` (integrado GNS3) | `nat0` | Bridge `virbr0` (`libvirt` `default`) | `192.168.122.1/24` | — | [`01-conectividad-pat.gns3`](01-conectividad-pat.gns3) |

---

## 3. Servicios configurados en `R1`

### 3.1. DHCP Server para `PC2` y `PC1`
- **Exclusiones:** `192.168.0.1`, `192.168.0.254`, `192.168.1.1`, `192.168.1.254`.
- **Pool `Lan1`:** red `192.168.0.0/24`, gateway `192.168.0.254`, DNS `8.8.8.8`, dominio `LAN1`.
- **Pool `LAN2`:** red `192.168.1.0/24`, gateway `192.168.1.254`, DNS `8.8.8.8`, dominio `LAN2`.

### 3.2. NAT / PAT (Overload)
- **Interfaces:** `GigabitEthernet0/0` y `GigabitEthernet2/0` con `ip nat inside`; `GigabitEthernet3/0` con `ip address dhcp` e `ip nat outside`.
- **ACLs y traducción:**
  - `access-list 10 permit 192.168.0.0 0.0.0.255`
  - `access-list 20 permit 192.168.1.0 0.0.0.255`
  - `ip nat inside source list 10 interface GigabitEthernet3/0 overload`
  - `ip nat inside source list 20 interface GigabitEthernet3/0 overload`

---

## 4. Verificación realizada

1. **En `R1`:**
   - Ruta por defecto aprendida vía DHCP en `GigabitEthernet3/0`: `S* 0.0.0.0/0 [254/0] via 192.168.122.1`.
   - `ping 8.8.8.8` con origen `GigabitEthernet3/0` (`192.168.122.13`): **5/5 (100 %)**, `min/avg/max = 16/24/44 ms`.
2. **En `PC1` (VPCS):**
   - `ping 8.8.8.8`: **5/5 (100 %)**, `ttl=116`, `~25.2–27.6 ms`.
3. **Tabla NAT en `R1` (`show ip nat translations`):**
   - Traducciones ICMP activas desde `192.168.1.2` (*Inside local*) hacia `192.168.122.13` (*Inside global*) con destino `8.8.8.8` (*Outside local/global*).

---

## 5. Notas operativas y de restauración

- **Requisito en el host Linux:** la red `default` de `libvirt` (`virbr0`, `192.168.122.1/24`) debe estar activa para que el nodo `NAT1` arranque correctamente (`virsh --connect qemu:///system net-list --all`).
- **Nota sobre subredes:** `LAN2` (`192.168.1.0/24`) coincide con la subred doméstica habitual (`192.168.1.0/24`). Para tráfico a Internet (`8.8.8.8`, etc.) no hay conflicto porque `Gi3/0` opera en `192.168.122.0/24`; solo afectaría si se quisiera alcanzar equipos locales de una LAN real en ese mismo segmento desde `PC1`/`PC2`.
- **Persistencia:** las configuraciones están guardadas en [`project-files/`](project-files/dynamips/99008bb9-e421-4ab4-9817-e37ea1da8bda/configs/i1_startup-config.cfg) y exportadas para lectura directa en [`configs/`](configs/R1.cfg).
