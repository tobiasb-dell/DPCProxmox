#!/usr/bin/env python3
import json, os, pathlib, sys
def w(line, f): f.write(line + "\n")
params = (json.loads(os.environ.get('operation_inputs', '{}')) or {}).get('params', {})
work_dir = (json.loads(os.environ.get('operation_inputs', '{}')) or {}).get('work_dir', '/opt/pve-auto')

outdir = pathlib.Path(work_dir) / 'answer'
outdir.mkdir(parents=True, exist_ok=True)
answer_path = outdir / 'answer.toml'

# Build TOML according to https://pve.proxmox.com/wiki/Automated_Installation
with open(answer_path, 'w') as f:
    # [global]
    w('[global]', f)
    w(f'keyboard = "{params.get("keyboard","de")}"', f)
    w(f'country = "{params.get("country","de")}"', f)
    w(f'fqdn = "{params["fqdn"]}"', f)
    w(f'mailto = "{params.get("mailto","root@example.lab")}"', f)
    w(f'timezone = "{params.get("timezone","Europe/Berlin")}"', f)
    pw_hash = params.get('root_password_hashed', '').strip()
    pw_plain = params.get('root_password','').strip()
    if pw_hash:
        w(f'root-password-hashed = "{pw_hash}"', f)
    elif pw_plain:
        w(f'root-password = "{pw_plain}"', f)
    else:
        raise SystemExit("Either root_password_hashed or root_password must be provided.")
    keys = params.get('root_ssh_keys', [])
    if keys:
        arr = ', '.join([f'"{k}"' for k in keys])
        w(f'root-ssh-keys = [ {arr} ]', f)

    # [network]
    w('\n[network]', f)
    ns = params.get('network_source', 'from-dhcp')
    w(f'source = "{ns}"', f)
    if ns == 'from-answer':
        for key in ('cidr','gateway','dns'):
            val = params.get(key, '').strip()
            if not val:
                raise SystemExit(f"network_source=from-answer but missing {key}")
        w(f'cidr = "{params["cidr"]}"', f)
        w(f'gateway = "{params["gateway"]}"', f)
        w(f'dns = "{params["dns"]}"', f)

    # [disk-setup]
    w('\n[disk-setup]', f)
    fs = params.get('filesystem','zfs')
    w(f'filesystem = "{fs}"', f)
    if fs == 'zfs':
        raid = params.get('zfs_raid','raid1')
        disks = params.get('disk_list', [])
        if len(disks) < 2:
            raise SystemExit("ZFS selected: provide disk_list with >=2 devices.")
        arr = ', '.join([f'"{d}"' for d in disks])
        w(f'zfs.raid = "{raid}"', f)
        w(f'disk-list = [ {arr} ]', f)
    else:
        target = params.get('target_disk','').strip()
        if not target:
            raise SystemExit("Non-ZFS filesystem requires target_disk (e.g., sda).")
        w(f'target-disk = "{target}"', f)

    # [post-installation-webhook] (optional)
    if params.get('postinst_webhook_url','').strip():
        w('\n[post-installation-webhook]', f)
        w(f'url = "{params["postinst_webhook_url"]}"', f)
        fp = params.get('postinst_cert_fingerprint','').strip()
        if fp:
            w(f'cert-fingerprint = "{fp}"', f)

    # [first-boot] (optional)
    if params.get('first_boot_source','').strip():
        w('\n[first-boot]', f)
        w(f'source = "{params["first_boot_source"]}"', f)
        ordv = params.get('first_boot_ordering','before-network')
        w(f'ordering = "{ordv}"', f)

print(json.dumps({"answer_path": str(answer_path)}))
