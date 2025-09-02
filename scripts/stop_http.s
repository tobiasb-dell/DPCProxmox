# scripts/stop_http.sh
#!/usr/bin/env bash
set -euo pipefail
PIDFILE="${work_dir:-/opt/pve-auto}/www/http.pid"
[ -f "$PIDFILE" ] && kill "$(cat "$PIDFILE")" || true
