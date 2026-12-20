# Caso 03: Diagnóstico de *crashdump* en `Cisco IOSvL2` (`15.2(4.0.55)E`) bajo QEMU/KVM

- **Referencia en bitácora:** [`docs/hallazgos_y_resolucion.md` §3.3](../hallazgos_y_resolucion.md#33-fallo-de-cisco-iosvl2-1524055e-bajo-qemukvm)
- **Plataforma afectada:** `Cisco IOSvL2` (`vios_l2-adventerprisek9-m.vmdk.SSA.152-4.0.55.E`) sobre `QEMU` + `KVM`
- **Perfil técnico:** Triaje de fallos de sistema (*crashdump* Cisco IOS)

---

## 1. Síntoma reportado

Al arrancar un switch virtual `Cisco IOSvL2` basado en la compilación semanal `15.2(4.0.55)E` (*TEST ENGINEERING ESTG_WEEKLY BUILD*, 2015) sobre `QEMU` con aceleración `KVM`, el dispositivo entra en un bucle de reinicio antes de completar la inicialización de las interfaces y sin entregar consola operativa.

---

## 2. Extracto de evidencia en consola (sanitizado)

El volcado de consola muestra corrupción en bloques de memoria del pool `Processor`, seguida de `%Software-forced reload` y una excepción de CPU:

```text
Cisco IOS Software, vios_l2 Software (vios_l2-ADVENTERPRISEK9-M), Version 15.2(4.0.55)E, TEST ENGINEERING ESTG_WEEKLY BUILD, synced to  END_OF_FLO_ISP

validblock_diagnose, code = 2
current memory block, bp = 0x189461A0,
memorypool type is Processor
bp->next(0x0) not in any mempool
bp_prev(0xFFFFFFEC) not in any mempool
...
%Software-forced reload
...
*Dec 17 03:20:51.238: %SYS-2-LINKED: Bad dequeue of 189461C8 in queue 13EAFE38 -Process= "EEM ED ND", ipl= 6, pid= 66
*Dec 17 03:20:51.338: %SYS-3-BADMAGIC: Corrupt block at 189461A0 (magic 00000000)
*Dec 17 03:20:51.339: %SYS-6-BLKINFO: Corrupted magic value in in-use block blk 189461A0, words 0
```

En el siguiente reinicio automático se repite el fallo con desbordamiento de zona roja (*redzone overrun*) y detención por excepción de CPU:

```text
validblock_diagnose, code = 1
...
*Dec 17 03:21:03.438: %SYS-3-OVERRUN: Block overrun at 1946F008 (red zone 14FC634C)
*Dec 17 03:21:03.439: %SYS-6-BLKINFO: Corrupted redzone blk 1946F008, words 16, alloc 907B3B, InUse, dealloc 0, rfcnt 1
CPU exception occurred: Overflow(4) (SIGSTOP, 4, 0x4)
Unexpected exception to CPU: vector 4, PC/EIP = 0x8E1659
```

---

## 3. Interpretación técnica y resolución

1. **Descartar error de configuración:** el crash ocurre en memoria del kernel IOS (`Processor` mempool, proceso `"EEM ED ND"`, antes de existir `startup-config`), por lo que no se trata de un error de sintaxis ni de permisos de `libvirt`/`KVM`.
2. **Correlación de versión:** la compilación `15.2(4.0.55)E` es una *weekly build* de ingeniería de 2015 con incompatibilidad conocida bajo versiones modernas de `QEMU`/KVM.
3. **Resolución:** actualizar la plantilla `Cisco IOSvL2` en GNS3 a `vios_l2-adventerprisek9-m.ssa.high_iron_20200929.qcow2` (`15.2(20200924:215240)`), verificando arranque estable hasta el prompt `Switch>` con KVM habilitado.
