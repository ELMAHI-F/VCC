#!/usr/bin/env bash
# Exercices 3 et 4 : ISO + création de la VM source.
# Usage : create_vm.sh [--text]   (--text : installation en console série, sans VNC)
set -euo pipefail
source "$(dirname "$0")/env.sh"

echo "== ISO Ubuntu Server =="
if [ ! -s "$ISO" ]; then
  sudo rm -f "$ISO"
  wget -q https://releases.ubuntu.com/24.04/SHA256SUMS -O /tmp/SHA256SUMS
  ISONAME=$(grep 'live-server-amd64.iso' /tmp/SHA256SUMS | awk '{print $2}' | tr -d '*' | sort -V | tail -n 1)
  echo "Fichier choisi : $ISONAME"
  sudo wget -c -O "$ISO" "https://releases.ubuntu.com/24.04/$ISONAME"
  EXPECTED=$(grep "$ISONAME" /tmp/SHA256SUMS | awk '{print $1}')
  echo "$EXPECTED  $ISO" | sha256sum -c -
fi
sudo chmod 644 "$ISO"; ls -lh "$ISO"

echo "== Réseau =="
sudo virsh -c "$LV" net-start default 2>/dev/null || true
sudo virsh -c "$LV" net-autostart default
sudo virsh -c "$LV" net-list --all

echo "== Création de $VM =="
refuse_if_exists "$DISK"
virt-install --osinfo list | grep -i "$OSVAR" >/dev/null || { echo "Variante $OSVAR inconnue" >&2; exit 1; }

COMMON=(--connect "$LV" --name "$VM" --memory 2048 --vcpus 2
  --disk "path=$DISK,size=15,format=qcow2,bus=virtio"
  --network network=default,model=virtio
  --channel unix,target_type=virtio,name=org.qemu.guest_agent.0
  --os-variant "$OSVAR")

if [ "${1:-}" = "--text" ]; then
  sudo virt-install "${COMMON[@]}" \
    --location "$ISO,kernel=casper/vmlinuz,initrd=casper/initrd" \
    --extra-args 'console=ttyS0,115200n8' --graphics none --console pty,target_type=serial
else
  sudo virt-install "${COMMON[@]}" \
    --cdrom "$ISO" --graphics vnc,listen=127.0.0.1 --noautoconsole
  echo "VNC local : $(sudo virsh -c "$LV" vncdisplay "$VM")  (tunnel : ssh -L 5900:127.0.0.1:5900 user@hôte)"
fi

cat <<MSG

Pendant l'installation : nom d'hôte srv-source, DHCP, OpenSSH server coché, sans chiffrement.
Après l'installation, si la VM est éteinte :  sudo virsh -c $LV start $VM
Puis, DANS la VM :  bash inside_vm.sh setup
MSG
