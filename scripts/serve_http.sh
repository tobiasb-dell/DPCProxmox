# scripts/serve_http.sh
#!/usr/bin/env bash
set -euo pipefail
eval "$(python3 - <<'PY'
import json, os
inp = json.loads(os.environ.get('operation_inputs','{}'))
print(f'export work_dir="{inp.get("work_dir","/opt/pve-auto")}"')
print(f'export port="{inp.get("port",8000)}"')
print(f'export serve_iso="{str(inp.get("serve_iso", True)).lower()}"')
PY
)"
mkdir -p "${work_dir}/www"
if [ "${serve_iso}" = "true" ]; then
  cp -f "${work_dir}/out/pve-auto.iso" "${work_dir}/www/pve-auto.iso"
fi
# Write a minimal index
cat > "${work_dir}/www/index.html" <<EOF
<html><body>
<h3>Proxmox Automated ISO</h3>
<ul>
  <li>pve-auto.isopve-auto.iso</a></li>
  <li>../answer/answer.tomlanswer.toml</a> (if using HTTP mode)</li>
</ul>
</body></html>
EOF
# Start simple HTTP server in background
nohup python3 -m http.server "${port}" --directory "${work_dir}/www" >/var/log/pve-auto-http.log 2>&1 &
echo $! > "${work_dir}/www/http.pid"
