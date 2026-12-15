#!/bin/bash
# Robot local: el Ministerio bloquea los servidores de GitHub, así que la descarga se hace desde este Mac.
# Lo ejecuta launchd (~/Library/LaunchAgents/com.jimbernat.gasolineras.plist).
set -euo pipefail
cd "$(dirname "$0")/.."
API="https://sedeaplicaciones.minetur.gob.es/ServiciosRESTCarburantes/PreciosCarburantes/EstacionesTerrestres/"
UA="Mozilla/5.0 (gasolineras-app)"
MAX=6
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
echo "--- $(date '+%Y-%m-%d %H:%M:%S')"
git pull -q --rebase

ok=0
for intento in $(seq 1 "$MAX"); do
  if curl -sf --max-time 180 -A "$UA" -o "$tmp" "$API" \
     && /usr/bin/python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$tmp"; then
    ok=1
    break
  fi
  echo "Intento $intento/$MAX fallido (Ministerio no disponible o respuesta no válida)"
  if [ "$intento" -lt "$MAX" ]; then sleep $((intento * 30)); fi
done
if [ "$ok" -ne 1 ]; then
  echo "No se pudo descargar tras $MAX intentos; se reintenta en la próxima pasada"
  exit 1
fi

/usr/bin/python3 scripts/update.py "$tmp"
git add data
if git diff --cached --quiet; then echo "Sin cambios"; exit 0; fi
git -c user.name="gasolineras-robot" -c user.email="jimbernat@mac.com" commit -qm "Datos $(date '+%Y-%m-%d %H:%M')"
git push -q
echo "Subido"
