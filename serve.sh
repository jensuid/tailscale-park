#!/usr/bin/env bash
# Sajikan modul Tailscale ke HP lewat tailnet.
#   http.server lokal (127.0.0.1)  +  tailscale serve (HTTPS, tailnet-only)
# Catatan: `tailscale serve <folder>` tidak dipakai karena butuh root;
#          `tailscale serve --bg <port>` cukup, jadi HTTP server kecil tetap dijalankan.
#
# Pemakaian: ./serve.sh [start|stop|status|url|qr|inbox ...]
set -uo pipefail

SOCK="/Users/jensu/Library/Application Support/TailscaleCLI/tailscaled.sock"
PORT="${PORT:-8770}"
DEMO_PORT="${DEMO_PORT:-8771}"
DIR="$(cd "$(dirname "$0")" && pwd)"
SITE="$DIR/site"
SRC="$DIR/tailscale-belajar.html"

ts() { tailscale --socket="$SOCK" "$@"; }

hostname_url() {
  ts status --json 2>/dev/null \
    | python3 -c 'import json,sys; print("https://" + json.load(sys.stdin)["Self"]["DNSName"].rstrip(".") + "/")'
}

show_qr() {
  local url; url="$(hostname_url)"
  if [ -f "$DIR/vendor/qrcode/__init__.py" ] && [ -f "$DIR/qr.py" ]; then
    PYTHONPATH="$DIR/vendor" python3 "$DIR/qr.py" "$url" || true
  else
    echo "QR belum tersedia (folder vendor/ hilang). Buka URL-nya langsung: $url"
  fi
}

start() {
  mkdir -p "$SITE"
  cp "$SRC" "$SITE/index.html"
  if ! curl -sf -o /dev/null "http://127.0.0.1:$PORT/"; then
    (nohup python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$SITE" \
      >/tmp/tailscale-belajar-http.log 2>&1 &)
    sleep 1
  fi
  # layanan kedua: aplikasi kecil di port lain, dipasang di /demo (studi kasus di modul)
  if [ -f "$DIR/demo_app.py" ] && ! curl -sf -o /dev/null "http://127.0.0.1:$DEMO_PORT/"; then
    (nohup python3 "$DIR/demo_app.py" >/tmp/tailscale-belajar-demo.log 2>&1 &)
    sleep 1
  fi
  ts serve --bg "$PORT" >/dev/null
  if curl -sf -o /dev/null "http://127.0.0.1:$DEMO_PORT/"; then
    ts serve --bg --set-path /demo "$DEMO_PORT" >/dev/null
  fi
  echo "Modul siap. Buka di HP (Tailscale harus aktif): $(hostname_url)"
  echo "  modul : $(hostname_url)  ·  demo: $(hostname_url)demo"
  ts serve status
  echo
  show_qr
}

stop() {
  ts serve --https=443 off >/dev/null 2>&1 || ts serve reset >/dev/null 2>&1
  pkill -f "http.server $PORT" >/dev/null 2>&1
  pkill -f "demo_app.py" >/dev/null 2>&1
  echo "Berhenti."
}

case "${1:-start}" in
  start)  start ;;
  stop)   stop ;;
  status) ts serve status ;;
  url)    hostname_url ;;
  qr)     show_qr ;;
  inbox)  shift; exec "$DIR/inbox.sh" "${@:-status}" ;;
  *)      echo "Pemakaian: $0 [start|stop|status|url|qr|inbox <install|status|pull|logs|uninstall>]"; exit 1 ;;
esac
