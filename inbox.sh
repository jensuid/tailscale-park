#!/usr/bin/env bash
# Tarik file Taildrop yang dikirim dari perangkat lain ke ~/Downloads, otomatis.
#
# Kenapa perlu: di Mac ini Tailscale berjalan sebagai daemon CLI (tailscaled),
# bukan aplikasi Tailscale.app, jadi file yang dikirim dari HP tertahan di inbox
# sampai ada yang menjalankan `tailscale file get`. Skrip ini memasang proses
# yang melakukannya terus-menerus di background (lewat LaunchAgent).
#
# Pemakaian: ./inbox.sh [install|start|stop|status|uninstall|pull|logs]
set -uo pipefail

SOCK="/Users/jensu/Library/Application Support/TailscaleCLI/tailscaled.sock"
DEST="${DEST:-$HOME/Downloads}"
LABEL="com.jensu.taildrop-inbox"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
TSBIN="$(command -v tailscale || echo /Users/jensu/.local/bin/tailscale)"
LOG="/tmp/tailscale-inbox.log"
UID_NUM="$(id -u)"

ts() { tailscale --socket="$SOCK" "$@"; }

write_plist() {
  mkdir -p "$(dirname "$PLIST")"
  cat > "$PLIST" <<PLISTEOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>$TSBIN</string>
    <string>--socket=$SOCK</string>
    <string>file</string>
    <string>get</string>
    <string>--loop</string>
    <string>--conflict</string>
    <string>rename</string>
    <string>$DEST</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
</dict>
</plist>
PLISTEOF
  plutil -lint "$PLIST"
}

install_agent() {
  write_plist
  launchctl bootout "gui/$UID_NUM/$LABEL" >/dev/null 2>&1
  launchctl bootstrap "gui/$UID_NUM" "$PLIST" && echo "LaunchAgent terpasang — aktif setiap login."
  sleep 1
  status_agent
}

uninstall_agent() {
  launchctl bootout "gui/$UID_NUM/$LABEL" >/dev/null 2>&1
  rm -f "$PLIST"
  echo "Terhapus. Inbox kembali manual: tailscale --socket=\"$SOCK\" file get $DEST"
}

status_agent() {
  if launchctl print "gui/$UID_NUM/$LABEL" >/dev/null 2>&1; then
    echo "Aktif (LaunchAgent: $LABEL)"
    pgrep -fl "file get --loop" | sed 's/^/  /'
    echo "  tujuan : $DEST"
    echo "  log    : $LOG"
  else
    echo "Tidak aktif. Pasang dengan: $0 install"
  fi
}

pull_once() { ts file get "$DEST" && echo "Inbox ditarik ke $DEST"; }

case "${1:-status}" in
  install)   install_agent ;;
  uninstall) uninstall_agent ;;
  status)    status_agent ;;
  pull)      pull_once ;;
  logs)      tail -n 20 "$LOG" 2>/dev/null || echo "Belum ada log." ;;
  start)     launchctl kickstart "gui/$UID_NUM/$LABEL" >/dev/null 2>&1 && echo "Dijalankan." ;;
  stop)      launchctl bootout "gui/$UID_NUM/$LABEL" >/dev/null 2>&1 && echo "Dihentikan (tetap terpasang; hidup lagi saat login)." ;;
  *)         echo "Pemakaian: $0 [install|uninstall|status|pull|logs|start|stop]"; exit 1 ;;
esac
