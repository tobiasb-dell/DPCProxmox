
# Proxmox VE Automated Bare-Metal Installation via Cloudify

This project provides a Cloudify blueprint and supporting scripts to automate the installation of Proxmox VE on bare-metal servers using Proxmox's official unattended installation mechanism.

---

## 📌 Overview

The blueprint orchestrates the following steps:

1. **Render `answer.toml`**: Generates a Proxmox answer file with system, network, and storage configuration.
2. **Build ISO**: Embeds the answer file into a Proxmox ISO using `proxmox-auto-install-assistant`.
3. **Serve ISO (optional)**: Hosts the ISO via HTTP for remote mounting.
4. **Boot via IPMI (optional)**: Sets one-time boot to virtual CD and power cycles the server.

---

## ✅ Prerequisites

- Cloudify Manager (with central deployment agent).
- Debian-based host with:
  - `proxmox-auto-install-assistant`
  - `xorriso`
  - `ipmitool` (optional)
- Proxmox VE ISO URL.
- BMC/IPMI credentials (optional).

---

## 📦 Blueprint Structure

The blueprint is written in TOSCA DSL and includes:

- **Inputs**: Hostname, keyboard, timezone, root credentials, network/storage config.
- **Nodes**:
  - `answer_file`: Renders `answer.toml`.
  - `iso_builder`: Prepares ISO.
  - `http_server`: Serves ISO.
  - `ipmi_boot`: Boots server via IPMI.
- **Capabilities**: Outputs ISO path/URL and answer file path.

---

## 🛠 Helper Scripts

Located in the `scripts/` directory:

- `render_answer.py`: Generates `answer.toml`.
- `build_iso.sh`: Prepares ISO with embedded or HTTP-fetched answer file.
- `serve_http.sh` / `stop_http.sh`: Hosts ISO via Python HTTP server.
- `ipmi_boot_cdrom.sh`: Boots server via IPMI to virtual CD.

---

## 🚀 Usage

1. **Upload Blueprint**:
   ```bash
   cfy blueprints upload -b pve-baremetal proxmox-ve-baremetal-blueprint.yaml
   ```

2. **Create Deployment**:
   ```bash
   cfy deployments create pve01-deploy -b pve-baremetal      -i fqdn=pve01.example.lab      -i pve_iso_url="https://your.mirror/proxmox-ve_8.3-1.iso"      -i filesystem=zfs -i zfs_raid=raid1 -i disk_list='["sda","sdb"]'      -i network_source=from-dhcp      -i boot_via_ipmi=true -i ipmi_host=10.0.0.50 -i ipmi_user=admin -i ipmi_password='***'
   ```

3. **Install**:
   ```bash
   cfy executions start -d pve01-deploy install
   ```

4. **Mount ISO**:
   - Use IPMI or manually mount ISO via BMC.

---

## 🔄 Switching to HTTP Answer File

Set `fetch_mode=http` and provide `http_answer_baseurl`. Configure DHCP/DNS for automatic discovery if needed.

---

## 📄 Example `answer.toml`

```toml
[global]
keyboard = "de"
country  = "de"
fqdn     = "pve01.example.lab"
mailto   = "root@example.lab"
timezone = "Europe/Berlin"
root-password-hashed = "$6$...."
root-ssh-keys = ["ssh-ed25519 AAAA..."]

[network]
source = "from-dhcp"

[disk-setup]
filesystem = "zfs"
zfs.raid   = "raid1"
disk-list  = ["sda", "sdb"]

[post-installation-webhook]
url = "https://ops.example.lab/proxmox/postinst"
cert-fingerprint = "AA:E8:CB:95:B1:..."

[first-boot]
source   = "from-iso"
ordering = "before-network"
```

---

## 📚 References

- [Cloudify Blueprint Guide](https://docs.cloudify.co/latest/trial_getting_started/introduction_to_blueprints/writing_blueprint/)
- [Proxmox VE Automated Installation](https://pve.proxmox.com/wiki/Automated_Installation)

---

## 🧩 Next Steps

- Customize disk layout, network filters, post-install hooks.
- Add Redfish support for OOB boot.
- Integrate Ansible for post-install configuration.

