#!/usr/bin/env bash
set -euo pipefail

IMG_DIR="/var/lib/libvirt/images"
UBUNTU_BASE="${IMG_DIR}/ubuntu-24.04-base.qcow2"
ROCKY_BASE="${IMG_DIR}/rocky-9-base.qcow2"
SSH_PUB_KEY="$(cat "${HOME}/.ssh/bd2c_tp2.pub")"
WORK_DIR="/tmp/tp3-nocloud"
mkdir -p "$WORK_DIR"

# Format : name|ip|os|base_image|os_variant|nic_name
VMS=(
  "web01|192.168.122.101|ubuntu|${UBUNTU_BASE}|ubuntu24.04|enp1s0"
  "db01|192.168.122.102|rocky|${ROCKY_BASE}|rocky9|enp1s0"
  "s301|192.168.122.103|ubuntu|${UBUNTU_BASE}|ubuntu24.04|enp1s0"
)

provision_vm() {
  local name="$1"
  local ip="$2"
  local os="$3"
  local base_img="$4"
  local os_variant="$5"
  local nic="$6"

  if sudo virsh dominfo "$name" >/dev/null 2>&1; then
    echo "La VM $name existe déjà. Démarrage si arrêtée..."
    if [ "$(sudo virsh domstate "$name")" != "running" ]; then
      sudo virsh start "$name"
    fi
    return 0
  fi

  local vm_dir="${WORK_DIR}/${name}"
  mkdir -p "$vm_dir"

  local sudo_group="sudo"
  if [ "$os" = "rocky" ]; then
    sudo_group="wheel"
  fi

  cat > "${vm_dir}/meta-data" <<EOF
instance-id: iid-${name}-$(date +%s)
local-hostname: ${name}
EOF

  cat > "${vm_dir}/user-data" <<EOF
#cloud-config
hostname: ${name}
manage_etc_hosts: true
users:
  - default
  - name: clouduser
    shell: /bin/bash
    groups: [${sudo_group}]
    sudo: "ALL=(ALL) NOPASSWD:ALL"
    lock_passwd: true
    ssh_authorized_keys:
      - ${SSH_PUB_KEY}
ssh_pwauth: false
package_update: false
packages:
  - python3
EOF

  cat > "${vm_dir}/network-config" <<EOF
version: 2
ethernets:
  ${nic}:
    dhcp4: false
    addresses:
      - ${ip}/24
    routes:
      - to: default
        via: 192.168.122.1
    nameservers:
      addresses:
        - 192.168.122.1
        - 1.1.1.1
EOF

  local seed_iso="${IMG_DIR}/${name}-seed.iso"
  local vm_disk="${IMG_DIR}/${name}.qcow2"

  sudo genisoimage -output "$seed_iso" -volid cidata -joliet -rock \
    "${vm_dir}/user-data" "${vm_dir}/meta-data" "${vm_dir}/network-config"

  sudo qemu-img create -f qcow2 -F qcow2 -b "$base_img" "$vm_disk" 20G

  sudo virt-install --connect qemu:///system \
    --name "$name" \
    --memory 2048 \
    --vcpus 2 \
    --disk "path=${vm_disk},format=qcow2,bus=virtio" \
    --disk "path=${seed_iso},device=cdrom" \
    --network "network=default,model=virtio" \
    --import \
    --os-variant "$os_variant" \
    --graphics none \
    --noautoconsole
}

for entry in "${VMS[@]}"; do
  IFS='|' read -r name ip os base_img os_variant nic <<< "$entry"
  echo "=== Provisionnement de $name ($ip, $os) ==="
  provision_vm "$name" "$ip" "$os" "$base_img" "$os_variant" "$nic"
done

echo "=== Attente de la disponibilité SSH et de Cloud-Init ==="
for entry in "${VMS[@]}"; do
  IFS='|' read -r name ip _ <<< "$entry"
  echo "Attente de $name ($ip)..."
  for _ in $(seq 1 60); do
    if ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=3 -i "${HOME}/.ssh/bd2c_tp2" "clouduser@${ip}" "true" 2>/dev/null; then
      break
    fi
    sleep 3
  done
  ssh -i "${HOME}/.ssh/bd2c_tp2" "clouduser@${ip}" "sudo cloud-init status --wait && python3 --version && sudo -n true && hostname"
done

echo "Toutes les VM TP3 sont prêtes et joignables."
