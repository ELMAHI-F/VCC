#!/usr/bin/env bash
# À exécuter DANS la VM source (pas sur l'hôte).
# Usage : inside_vm.sh setup      (exercice 5)
#         inside_vm.sh template   (exercice 9 : prépare cloud-init puis éteint la VM)
set -euo pipefail
case "${1:-}" in
setup)
  sudo hostnamectl set-hostname srv-source
  sudo apt update
  sudo apt install -y cloud-init qemu-guest-agent openssh-server
  sudo systemctl enable --now ssh
  sudo systemctl start qemu-guest-agent
  sudo mkdir -p /opt/tp1
  echo "Version applicative TP1 : v1" | sudo tee /opt/tp1/version.txt
  hostnamectl; cat /etc/machine-id; ip -br addr; cat /opt/tp1/version.txt
  sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
  systemctl status qemu-guest-agent --no-pager || true
  ;;
template)
  echo "--- Contrôle réseau (doit être DHCP, sans MAC imposée) ---"
  sudo cat /etc/netplan/*.yaml
  read -r -p "Netplan correct (DHCP, sans macaddress) ? [o/N] " R; [ "$R" = "o" ] || exit 1
  sudo mkdir -p /etc/cloud/cloud.cfg.d
  cat <<'CFG' | sudo tee /etc/cloud/cloud.cfg.d/99-z-tp.cfg
datasource_list: [ NoCloud, None ]
preserve_hostname: false
ssh_deletekeys: true
ssh_genkeytypes: [rsa, ecdsa, ed25519]
CFG
  sudo rm -f /etc/cloud/cloud-init.disabled
  cloud-init clean --help | grep -E "seed|logs"
  sudo cloud-init clean --logs --seed
  echo "Extinction. NE PAS redémarrer la source avant la copie du template."
  sudo poweroff
  ;;
*) echo "Usage : $0 setup|template" >&2; exit 2 ;;
esac
