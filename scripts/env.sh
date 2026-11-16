#!/usr/bin/env bash
# Configuration commune. Usage : source scripts/env.sh
export PREFIX="${PREFIX:-ubuntu}"
export OSVAR="${OSVAR:-ubuntu24.04}"
export ISO=/var/lib/libvirt/boot/ubuntu.iso
export VM="${PREFIX}-vm01"
export CLONE="${PREFIX}-vm02"
export RESTORE="${PREFIX}-restore01"
export IMGDIR=/var/lib/libvirt/images
export DISK="$IMGDIR/$VM.qcow2"
export CAPTURE="$IMGDIR/${PREFIX}-os-capture-v1.qcow2"
export TEMPLATE="$IMGDIR/${PREFIX}-template-v1.qcow2"
export LV="qemu:///system"
export PREUVES="${PREUVES:-$HOME/tp1-kvm/preuves}"
mkdir -p "$PREUVES"

virsh_() { sudo virsh -c "$LV" "$@"; }

# Attend l'arrêt effectif d'une VM (shutdown ne bloque pas).
wait_shutdown() {
  local d="$1" s i
  s=$(virsh_ domstate "$d")
  [ "$s" = "shut off" ] && { echo "$d déjà arrêtée"; return 0; }
  virsh_ shutdown "$d" >/dev/null
  for i in $(seq 1 60); do
    s=$(virsh_ domstate "$d"); echo "[$i] $d : $s"
    [ "$s" = "shut off" ] && return 0
    sleep 3
  done
  echo "ERREUR : $d ne s'arrête pas" >&2; return 1
}

# Refuse d'écraser un fichier existant.
refuse_if_exists() { if [ -e "$1" ]; then echo "STOP : $1 existe déjà, choisir un autre nom" >&2; exit 1; fi; }
