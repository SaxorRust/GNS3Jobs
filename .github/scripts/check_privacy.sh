#!/usr/bin/env bash
set -euo pipefail

# Verifica que ningún archivo rastreado por Git contenga rutas locales personales,
# volcados prohibidos, llaves privadas o términos bloqueados vía PRIVACY_BLOCKLIST_REGEX.

errors=0

FORBIDDEN_PATHS_REGEX='^(volcadosSistema/|.*\.env(\..+)?$|.*\.iourc$|(.*/)?iourc\.txt$|.*\.(log|pcap|pcapng|cap|db|sqlite|sqlite3|nvram|ghost|gns3project|bin|image|qcow2|vmdk|ova|iso)$|(.*/)?(salidaComandos|salidaRouter|crashdump).*)'
LOCAL_PATHS_REGEX='(file:///(home|Users|C:/Users)/|/(home|Users)/[A-Za-z0-9._-]+/|/(run/media|media)/[A-Za-z0-9._-]+/|C:\\Users\\[A-Za-z0-9._-]+\\)'
PRIVATE_KEY_REGEX='-----BEGIN ((RSA|EC|OPENSSH|DSA|PGP) )?PRIVATE KEY-----'

while IFS= read -r -d '' file; do
  # Ignorar .env.example si llegara a existir
  if [ "${file}" = ".env.example" ]; then
    continue
  fi

  if [[ "${file}" =~ ${FORBIDDEN_PATHS_REGEX} ]]; then
    echo "ERROR [archivo prohibido]: ${file}"
    errors=$((errors + 1))
  fi

  # Evitar falsos positivos contra las propias definiciones de patrones
  if [ "${file}" = ".github/scripts/check_privacy.sh" ]; then
    continue
  fi

  # Omitir archivos binarios si existieran
  if ! grep -Iq . "${file}" 2>/dev/null; then
    continue
  fi

  if grep -nE "${LOCAL_PATHS_REGEX}" "${file}" >/dev/null 2>&1; then
    echo "ERROR [ruta local/personal detectada]: ${file}"
    grep -nE "${LOCAL_PATHS_REGEX}" "${file}" | sed 's/^/  -> /'
    errors=$((errors + 1))
  fi

  if grep -nE "${PRIVATE_KEY_REGEX}" "${file}" >/dev/null 2>&1; then
    echo "ERROR [llave privada detectada]: ${file}"
    errors=$((errors + 1))
  fi

  if [ -n "${PRIVACY_BLOCKLIST_REGEX:-}" ]; then
    matched_lines="$(grep -inE "${PRIVACY_BLOCKLIST_REGEX}" "${file}" | cut -d: -f1 || true)"
    if [ -n "${matched_lines}" ]; then
      # No imprimir el texto coincidente para evitar exponer términos del Secret en logs
      echo "ERROR [término bloqueado por PRIVACY_BLOCKLIST_REGEX]: ${file} (líneas: $(echo "${matched_lines}" | tr '\n' ',' | sed 's/,$//'))"
      errors=$((errors + 1))
    fi
  fi
done < <(git ls-files --cached --others --exclude-standard -z)

if [ "${errors}" -gt 0 ]; then
  echo
  echo "Fallo de auditoría de privacidad: se encontraron ${errors} problema(s)."
  exit 1
fi

echo "Auditoría de privacidad OK: sin rutas locales, volcados prohibidos ni términos bloqueados."
