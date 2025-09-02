#!/usr/bin/env bash
set -euo pipefail

# Cloudify passes operation_inputs as JSON in env; pull what we need using jq if available, else naive parsing.
# For readability here, we expect three variables exported by Cloudify: work_dir, fetch_mode, pve_iso_url, http_answer_baseurl
eval "$(python3 - <<'PY'
import json, os
inp = json.loads(os.environ.get('operation_inputs','{}'))
for k in ('work_dir','fetch_mode','pve_iso_url','http_answer_baseurl'):
    v = (inp.get(k) or '')
    print(f'export {k}="{v}"')
PY
)"

mkdir -p "${work_dir}/iso" "${work_dir}/bin" "${work_dir}/out"

apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get install -y xorriso proxmox-auto-install-assistant curl ca-certificates

base_iso="${work_dir}/iso/base.iso"
out_iso="${work_dir}/out/pve-auto.iso"
answer_path="${work_dir}/answer/answer.toml"

[ -f "$base_iso" ] || curl -fL "${pve_iso_url}" -o "$base_iso"

if [ "${fetch_mode}" = "iso" ]; then
  proxmox-auto-install-assistant prepare-iso "$base_iso" \
    --fetch-from iso \
    --answer-file "${answer_path}" \
    --output "${out_iso}"
else
  # HTTP mode: bake the URL and optional fingerprint into ISO
  url="${http_answer_baseurl}"
  if [ -z "$url" ]; then
    echo "fetch_mode=http but http_answer_baseurl is empty"; exit 1
  fi
  proxmox-auto-install-assistant prepare-iso "$base_iso" \
    --fetch-from http \
    --url "${url}" \
    --output "${out_iso}"
fi
# Emit attributes for blueprint capabilities
cat > "${work_dir}/out/iso.json" <<EOF
{"iso_path": "${out_iso}", "iso_url": "http://$(hostname -f):${HTTP_PORT-8000}/pve-auto.iso"}
EOF

echo "{\"iso_path\": \"${out_iso}\", \"iso_url\": \"http://$(hostname -f):${HTTP_PORT-8000}/pve-auto.iso\"}"
