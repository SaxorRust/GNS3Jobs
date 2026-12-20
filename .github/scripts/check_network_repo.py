#!/usr/bin/env python3
"""Audita integridad estructural y postura de seguridad básica en topologias/."""

from __future__ import annotations

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
TOPOLOGIES_DIR = ROOT / "topologias"

LOCAL_PATH_RE = re.compile(
    r"(/home/[A-Za-z0-9._-]+/|/Users/[A-Za-z0-9._-]+/|C:\\\\Users\\\\[A-Za-z0-9._-]+\\\\)"
)

# Topologías piloto iniciales donde los defaults inseguros de IOS se reportan como aviso.
BASELINE_LABS = {"01-conectividad-pat", "02-ospf-area-simple"}

SECURITY_RULES: tuple[tuple[str, re.Pattern[str], str], ...] = (
    (
        "no-password-encryption",
        re.compile(r"^\s*no service password-encryption\b", re.MULTILINE),
        "Falta 'service password-encryption'",
    ),
    (
        "vty-transport-all-or-telnet",
        re.compile(r"^\s*transport input\s+(?:all|telnet)\b", re.MULTILINE),
        "VTY permite telnet o todos los transportes ('transport input all/telnet')",
    ),
    (
        "snmp-default-community",
        re.compile(r"^\s*snmp-server community\s+(?:public|private)\b", re.MULTILINE | re.IGNORECASE),
        "Comunidad SNMP por defecto ('public'/'private')",
    ),
    (
        "http-server-enabled",
        re.compile(r"^\s*ip http (?:secure-)?server\b", re.MULTILINE),
        "Servidor HTTP/HTTPS de administración habilitado sin verificación",
    ),
)


def audit_topology(lab_dir: pathlib.Path) -> tuple[list[str], list[str]]:
    """Valida archivos requeridos, JSON .gns3 y reglas de postura en configs/*.cfg."""
    errors: list[str] = []
    warnings: list[str] = []
    lab_name = lab_dir.name

    readme = lab_dir / "README.md"
    if not readme.is_file():
        errors.append(f"[{lab_name}] Falta README.md")

    gns3_file = lab_dir / f"{lab_name}.gns3"
    if not gns3_file.is_file():
        errors.append(f"[{lab_name}] Falta descriptor '{lab_name}.gns3'")
    else:
        raw_gns3 = gns3_file.read_text(encoding="utf-8")
        try:
            json.loads(raw_gns3)
        except json.JSONDecodeError as exc:
            errors.append(f"[{lab_name}] JSON inválido en {gns3_file.name}: {exc}")

        if LOCAL_PATH_RE.search(raw_gns3):
            errors.append(f"[{lab_name}] Ruta local detectada dentro de {gns3_file.name}")

    configs_dir = lab_dir / "configs"
    if not configs_dir.is_dir():
        errors.append(f"[{lab_name}] Falta directorio configs/")
        return errors, warnings

    cfg_files = sorted(list(configs_dir.glob("*.cfg")) + list(configs_dir.glob("*.vpc")))
    if not cfg_files:
        errors.append(f"[{lab_name}] El directorio configs/ no contiene archivos .cfg ni .vpc")
        return errors, warnings

    is_baseline = lab_name in BASELINE_LABS
    for cfg in sorted(configs_dir.glob("*.cfg")):
        content = cfg.read_text(encoding="utf-8", errors="replace")
        for rule_id, pattern, message in SECURITY_RULES:
            if pattern.search(content):
                finding = f"[{lab_name}/{cfg.name}] ({rule_id}) {message}"
                if is_baseline:
                    warnings.append(finding)
                else:
                    errors.append(finding)

    return errors, warnings


def main() -> int:
    if not TOPOLOGIES_DIR.is_dir():
        print("ERROR: No se encontró el directorio topologias/", file=sys.stderr)
        return 1

    lab_dirs = sorted(p for p in TOPOLOGIES_DIR.iterdir() if p.is_dir())
    if not lab_dirs:
        print("ERROR: No hay topologías en topologias/", file=sys.stderr)
        return 1

    all_errors: list[str] = []
    all_warnings: list[str] = []

    for lab_dir in lab_dirs:
        errors, warnings = audit_topology(lab_dir)
        all_errors.extend(errors)
        all_warnings.extend(warnings)

    for warning in all_warnings:
        print(f"AVISO [baseline]: {warning}")

    for error in all_errors:
        print(f"ERROR: {error}", file=sys.stderr)

    print(
        f"Resumen network-lint: {len(lab_dirs)} topología(s) revisada(s), "
        f"{len(all_warnings)} aviso(s), {len(all_errors)} error(es)."
    )
    return 1 if all_errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
