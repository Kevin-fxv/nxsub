#!/usr/bin/env bash
# Instalador de nxsub. Uso:
#   sudo ./install.sh              instala en /usr/local/bin/nxsub
#   sudo ./install.sh --uninstall  lo quita (no toca tus configs de nginx)
set -euo pipefail

DEST="/usr/local/bin/nxsub"
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/nxsub"

if [[ "${1:-}" == "--uninstall" ]]; then
  [[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo." >&2; exit 1; }
  rm -f "$DEST"
  echo "nxsub desinstalado. Tus .conf de nginx y los respaldos en /var/backups/nxsub no se tocaron."
  exit 0
fi

[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo:  sudo ./install.sh" >&2; exit 1; }
[[ -f "$SRC" ]]   || { echo "No encuentro el archivo 'nxsub' junto a install.sh." >&2; exit 1; }

command -v python3 >/dev/null || { echo "Falta python3:  sudo apt install python3" >&2; exit 1; }
python3 - <<'PY' || { echo "Se necesita Python 3.9 o superior." >&2; exit 1; }
import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)
PY

command -v nginx >/dev/null || echo "Aviso: nginx no esta instalado (sudo apt install nginx). nxsub lo necesita para validar y recargar."
command -v certbot >/dev/null || echo "Aviso: certbot no esta instalado; solo se necesita si quieres emitir certificados (sudo apt install certbot python3-certbot-nginx)."

install -m 0755 "$SRC" "$DEST"
echo "Instalado: $("$DEST" --version)  ->  $DEST"
echo "Pruebalo con:  sudo nxsub"
