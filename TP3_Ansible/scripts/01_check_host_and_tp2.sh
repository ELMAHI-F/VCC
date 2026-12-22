#!/usr/bin/env bash
set -euo pipefail

echo "=== [1/5] Vérification des outils sur l'hôte KVM / contrôleur Ansible ==="
REQUIRED_PKGS=(ansible cloud-image-utils genisoimage qemu-utils virtinst libvirt-clients curl jq)
MISSING_PKGS=()
for pkg in "${REQUIRED_PKGS[@]}"; do
  if ! dpkg -s "$pkg" >/dev/null 2>&1; then
    MISSING_PKGS+=("$pkg")
  fi
done

if [ ${#MISSING_PKGS[@]} -gt 0 ]; then
  echo "Installation des paquets manquants : ${MISSING_PKGS[*]}"
  sudo apt-get update
  sudo apt-get install -y "${MISSING_PKGS[@]}"
fi

ansible --version | head -n 3

echo "=== [2/5] Vérification du réseau libvirt 'default' ==="
if ! sudo virsh net-info default >/dev/null 2>&1; then
  echo "ERREUR : Le réseau libvirt 'default' est introuvable."
  exit 1
fi
sudo virsh net-autostart default >/dev/null 2>&1 || true
if [ "$(sudo virsh net-info default | awk '/Active:/ {print $2}')" != "yes" ]; then
  sudo virsh net-start default
fi
sudo virsh net-list --all

echo "=== [3/5] État actuel des VM et baux DHCP ==="
sudo virsh list --all
sudo virsh net-dhcp-leases default || true

echo "=== [4/5] Vérification des images de base QCOW2 (TP1/TP2) ==="
IMG_DIR="/var/lib/libvirt/images"
UBUNTU_BASE="${IMG_DIR}/ubuntu-24.04-base.qcow2"
ROCKY_BASE="${IMG_DIR}/rocky-9-base.qcow2"

if [ ! -f "$UBUNTU_BASE" ]; then
  echo "Image Ubuntu 24.04 absente, téléchargement de l'image cloud officielle..."
  sudo curl -fL "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img" -o "$UBUNTU_BASE"
fi

if [ ! -f "$ROCKY_BASE" ]; then
  echo "Image Rocky Linux 9 absente, téléchargement de l'image cloud officielle..."
  sudo curl -fL "https://dl.rockylinux.org/pub/rocky/9/images/x86_64/Rocky-9-GenericCloud-Base.latest.x86_64.qcow2" -o "$ROCKY_BASE"
fi

ls -lh "$UBUNTU_BASE" "$ROCKY_BASE"

echo "=== [5/5] Vérification de la clé SSH TP2/TP3 et des binaires MinIO ==="
SSH_KEY="${HOME}/.ssh/bd2c_tp2"
if [ ! -f "$SSH_KEY" ]; then
  mkdir -p "${HOME}/.ssh"
  chmod 700 "${HOME}/.ssh"
  ssh-keygen -t ed25519 -f "$SSH_KEY" -C "bd2c-tp2" -N ""
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
MINIO_FILES="${PROJECT_ROOT}/roles/minio/files"
mkdir -p "$MINIO_FILES"

if [ ! -f "${MINIO_FILES}/minio" ]; then
  echo "Téléchargement du binaire minio (Linux amd64)..."
  curl -fL "https://dl.min.io/server/minio/release/linux-amd64/minio" -o "${MINIO_FILES}/minio"
  curl -fL "https://dl.min.io/server/minio/release/linux-amd64/minio.sha256sum" -o "${MINIO_FILES}/minio.sha256"
  (cd "$MINIO_FILES" && sha256sum -c minio.sha256)
  chmod +x "${MINIO_FILES}/minio"
fi

if [ ! -f "${MINIO_FILES}/mc" ]; then
  echo "Téléchargement du client mc (Linux amd64)..."
  curl -fL "https://dl.min.io/client/mc/release/linux-amd64/mc" -o "${MINIO_FILES}/mc"
  curl -fL "https://dl.min.io/client/mc/release/linux-amd64/mc.sha256sum" -o "${MINIO_FILES}/mc.sha256"
  (cd "$MINIO_FILES" && sha256sum -c mc.sha256)
  chmod +x "${MINIO_FILES}/mc"
fi

echo "Prérequis hôte vérifiés avec succès."
