#!/usr/bin/env bash
# Exercices 1 et 2 : vérifier la virtualisation et installer KVM/libvirt (Ubuntu 24.04).
set -euo pipefail
source "$(dirname "$0")/env.sh"
U="${SUDO_USER:-$USER}"

echo "== Exercice 1 : virtualisation =="
lscpu | grep -E 'Architecture|Model name|Virtualization|Hypervisor' | tee "$PREUVES/ex1.txt"
N=$(grep -Eoc '(vmx|svm)' /proc/cpuinfo || true)
echo "vmx/svm : $N" | tee -a "$PREUVES/ex1.txt"
if [ "$N" -eq 0 ]; then
  echo "STOP : extensions absentes. Activer la virtualisation imbriquée (VMware : Processors > Virtualize Intel VT-x/EPT)." >&2
  exit 1
fi

echo "== Exercice 2 : installation =="
sudo apt update
sudo apt install -y qemu-kvm libvirt-daemon-system libvirt-clients \
  virtinst virt-manager virt-viewer qemu-utils libguestfs-tools genisoimage cloud-guest-utils
sudo systemctl enable --now libvirtd
sudo usermod -aG libvirt,kvm "$U"
sudo mkdir -p "$IMGDIR" /var/lib/libvirt/boot

echo "== Réseau NAT default =="
sudo virsh -c "$LV" net-start default 2>/dev/null || true
sudo virsh -c "$LV" net-autostart default
sudo virsh -c "$LV" net-list --all

echo "== Validation A =="
ls -l /dev/kvm; lsmod | grep kvm || true
sudo virsh -c "$LV" list --all
MANQUE=0
for c in virt-install virt-clone qemu-img virt-sysprep genisoimage; do
  command -v "$c" || { echo "MANQUANT: $c"; MANQUE=1; }
done
df -h /var
if [ "$MANQUE" -eq 0 ]; then echo ">>> Validation A OK (reconnectez-vous pour actualiser les groupes)"; else exit 1; fi
