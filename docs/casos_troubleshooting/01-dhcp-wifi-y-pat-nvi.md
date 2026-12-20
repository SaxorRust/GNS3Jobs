# Caso 01: Fallo DHCP sobre Wi-Fi (`managed`), sintaxis NVI y flujo NAT/PAT

- **Topología asociada:** [`01-conectividad-pat`](../../topologias/01-conectividad-pat/README.md)
- **Herramienta de verificación:** `tshark` (sobre capturas locales en enlaces `Gi3/0 <-> Cloud1/wlan0` y `Gi3/0 <-> NAT1/nat0`)
- **Perfil técnico:** Troubleshooting L2/L3 y análisis de tráfico

---

## 1. Resumen del incidente

Durante la puesta en marcha de [`01-conectividad-pat`](../../topologias/01-conectividad-pat/README.md) se presentaron tres comportamientos distintos de pérdida de conectividad hacia Internet:

1. **Sin asignación DHCP en WAN (`Gi3/0`):** conectando `R1` a un nodo `Cloud` enlazado a la tarjeta Wi-Fi del host (`wlan0` en modo `managed`), `R1` no obtenía IP.
2. **Tráfico de clientes saliendo sin traducir (`192.168.1.2 -> 8.8.8.8`):** tras migrar a `NAT1` (`virbr0`), el ping desde `PC1` atravesaba `R1` con su IP privada original sin recibir respuesta.
3. **Tráfico originado en `R1` desde interfaz `inside` (`192.168.0.254 -> 8.8.8.8`):** tampoco recibía respuesta a pesar de funcionar el PAT para los clientes `VPCS`.

---

## 2. Flujo comparado (fallo vs. resolución)

```mermaid
sequenceDiagram
    participant PC1 as PC1 (192.168.1.2)
    participant R1 as R1 (Gi3/0)
    participant Cloud as Cloud (Wi-Fi managed)
    participant NAT1 as NAT1 (virbr0 192.168.122.1)

    Note over R1,Cloud: Escenario A: Bridging directo sobre Wi-Fi
    R1->>Cloud: DHCP Discover (0.0.0.0 -> 255.255.255.255)
    Cloud--xR1: Sin DHCP Offer (0 respuestas)

    Note over PC1,NAT1: Escenario B: NAT1 + NVI mal aplicado (ip nat source)
    PC1->>R1: ICMP Echo Request (src 192.168.1.2 -> 8.8.8.8)
    R1->>NAT1: ICMP Echo Request SIN traducir (src 192.168.1.2, ttl 63)
    NAT1--xPC1: Sin retorno (IP privada no traducida)

    Note over PC1,NAT1: Escenario C: NAT1 + PAT clásico (ip nat inside source)
    R1->>NAT1: DHCP Request (192.168.122.13 -> 192.168.122.1)
    NAT1-->>R1: DHCP ACK (lease 192.168.122.13/24)
    PC1->>R1: ICMP Echo Request (src 192.168.1.2 -> 8.8.8.8)
    R1->>NAT1: ICMP Echo Request traducido (src 192.168.122.13, ttl 63)
    NAT1-->>R1: ICMP Echo Reply (dst 192.168.122.13, ttl 117)
    R1-->>PC1: ICMP Echo Reply
```

---

## 3. Evidencia en paquetes (`tshark`)

### 3.1. `Cloud` sobre Wi-Fi (`managed`): `DHCP Discover` sin `Offer`

Al filtrar el enlace hacia `Cloud1` por mensajes DHCP (`ip.src == 0.0.0.0` y `dhcp.option.dhcp == 2`), se observan reintentos periódicos de `R1` sin ninguna oferta de vuelta:

```bash
tshark -r R1_GigabitEthernet30_to_Cloud1_wlan0.pcap \
  -Y "dhcp && ip.src == 0.0.0.0" \
  -T fields -e frame.number -e frame.time_relative -e ip.src -e ip.dst -e _ws.col.Info
```

```text
116   11.399254000  0.0.0.0  255.255.255.255  DHCP Discover - Transaction ID 0xf7e
125   14.709493000  0.0.0.0  255.255.255.255  DHCP Discover - Transaction ID 0xf7e
153   18.734359000  0.0.0.0  255.255.255.255  DHCP Discover - Transaction ID 0xf7e
394   42.051870000  0.0.0.0  255.255.255.255  DHCP Discover - Transaction ID 0xf7f
418   45.725409000  0.0.0.0  255.255.255.255  DHCP Discover - Transaction ID 0xf7f
```

Comprobación de ofertas DHCP en la misma captura (`dhcp.option.dhcp == 2`): **`0` paquetes**.

### 3.2. Migración a `NAT1` (`virbr0`): DHCP operativo y contraste ICMP

Sobre `NAT1` (`virbr0`), el intercambio DHCP responde de inmediato en menos de 1 ms:

```text
1109 1774.372952 192.168.122.13 → 192.168.122.1 DHCP 333 DHCP Request  - Transaction ID 0xf89
1110 1774.373345 192.168.122.1 → 192.168.122.13 DHCP 342 DHCP ACK      - Transaction ID 0xf89
```

Y al inspeccionar los paquetes ICMP en `Gi3/0` (`tshark -r R1_GigabitEthernet30_to_NAT1_nat0.pcap -Y "icmp"`), quedan registrados los tres comportamientos:

1. **Antes de corregir la regla NAT (sintaxis NVI `ip nat source` sin `ip nat enable`):** el tráfico de `PC1` (`192.168.1.2`, `ttl=63`) sale de `Gi3/0` sin traducir y no obtiene respuesta:

   ```text
   1133 1806.550386  192.168.1.2 → 8.8.8.8      ICMP 98 Echo (ping) request  id=0x5162, seq=1/256, ttl=63
   1135 1808.554322  192.168.1.2 → 8.8.8.8      ICMP 98 Echo (ping) request  id=0x5362, seq=2/512, ttl=63
   ```

2. **Tráfico originado en `R1` especificando la IP de LAN (`192.168.0.254`, `ttl=255`):** también sale sin traducir porque no entra por la interfaz `ip nat inside`:

   ```text
   381  553.045413 192.168.0.254 → 8.8.8.8      ICMP 114 Echo (ping) request  id=0x0005, seq=0/0, ttl=255
   383  555.027635 192.168.0.254 → 8.8.8.8      ICMP 114 Echo (ping) request  id=0x0005, seq=1/256, ttl=255
   ```

3. **Después de corregir a PAT clásico (`ip nat inside source list ... overload`):** el mismo tráfico originado en `PC1` (`ttl=63`) sale ya traducido a `192.168.122.13` y recibe respuesta desde `8.8.8.8` (`ttl=117`):

   ```text
   1193 1895.293043 192.168.122.13 → 8.8.8.8      ICMP 98 Echo (ping) request  id=0xa962, seq=1/256, ttl=63
   1194 1895.304769      8.8.8.8 → 192.168.122.13 ICMP 98 Echo (ping) reply    id=0xa962, seq=1/256, ttl=117 (request in 1193)
   1195 1896.320859 192.168.122.13 → 8.8.8.8      ICMP 98 Echo (ping) request  id=0xaa62, seq=2/512, ttl=63
   1196 1896.335733      8.8.8.8 → 192.168.122.13 ICMP 98 Echo (ping) reply    id=0xaa62, seq=2/512, ttl=117 (request in 1195)
   ```

---

## 4. Causa raíz y resolución aplicada

| Síntoma | Causa raíz | Acción correctiva |
|---|---|---|
| `DHCP Discover` sin `Offer` sobre `Cloud` | Las interfaces Wi-Fi IEEE 802.11 en modo `managed` no realizan *bridging* L2 transparente para MACs virtuales distintas a la propia interfaz. | Sustituir `Cloud` sobre Wi-Fi por el nodo integrado `NAT` (`virbr0`). |
| `192.168.1.2 -> 8.8.8.8` sin traducir | Se configuró `ip nat source` (sintaxis NVI) mientras las interfaces tenían `ip nat inside` / `outside`. | Corregir a `ip nat inside source list <ACL> interface GigabitEthernet3/0 overload` (ver [`R1.cfg`](../../topologias/01-conectividad-pat/configs/R1.cfg)). |
| `192.168.0.254 -> 8.8.8.8` sin traducir | En NAT clásico, el tráfico originado localmente en el router no atraviesa la interfaz `inside` en el flujo de entrada. | Probar salida hacia Internet desde los clientes `PC1`/`PC2` o usando como origen la interfaz `outside` (`Gi3/0`). |
