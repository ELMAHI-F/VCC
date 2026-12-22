#!/usr/bin/env bash
# Exercices 6, 7 et 8.
# Usage : clone_vm.sh clone | capture | restore
set -euo pipefail
source "$(dirname "$0")/env.sh"

case "${1:-}" in
clone)   # Exercice 6 : clone complet
  wait_shutdown "$VM"
  refuse_if_exists "$IMGDIR/$CLONE.qcow2"
  sudo virt-clone --connect "$LV" --original "$VM" --name "$CLONE" --file "$IMGDIR/$CLONE.qcow2"
  echo "--- UUID"; virsh_ domuuid "$VM"; virsh_ domuuid "$CLONE"
  echo "--- MAC";  virsh_ domiflist "$VM"; virsh_ domiflist "$CLONE"
  virsh_ domblklist "$CLONE"
  sudo qemu-img info "$IMGDIR/$CLONE.qcow2"
  if sudo qemu-img info "$IMGDIR/$CLONE.qcow2" | grep -q 'backing file'; then
    echo "ERREUR : backing file présent, le clone n'est pas indépendant" >&2; exit 1
  else echo ">>> Clone complet : aucun backing file"; fi
  echo "Démarrer ensuite les VM et comparer machine-id, clés SSH, IP (voir docs/RAPPORT.md)."
  ;;
capture) # Exercice 7 : image d'OS non généralisée
  wait_shutdown "$VM"
  refuse_if_exists "$CAPTURE"
  sudo qemu-img convert -p -f qcow2 -O qcow2 "$DISK" "$CAPTURE"
  sudo qemu-img info "$CAPTURE"
  sudo qemu-img check -f qcow2 "$CAPTURE"
  sudo sha256sum "$CAPTURE" | tee "$PREUVES/capture.sha256"
  virsh_ dumpxml "$VM" > "$PREUVES/capture-config.xml"
  grep -E "firmware|loader" "$PREUVES/capture-config.xml" || echo "Firmware : BIOS (pas de loader UEFI)"
  echo ">>> Capture créée. Remplir la fiche d'image, puis tester : clone_vm.sh restore"
  ;;
restore) # Exercice 8 : réimport dans une copie de travail
  [ -e "$CAPTURE" ] || { echo "Capture introuvable : $CAPTURE" >&2; exit 1; }
  for d in "$VM" "$CLONE"; do
    if [ "$(virsh_ domstate "$d" 2>/dev/null || echo absent)" = "running" ]; then echo "Éteindre $d d'abord (identités identiques)" >&2; exit 1; fi
  done
  refuse_if_exists "$IMGDIR/$RESTORE.qcow2"
  sudo qemu-img convert -p -f qcow2 -O qcow2 "$CAPTURE" "$IMGDIR/$RESTORE.qcow2"
  sudo qemu-img check -f qcow2 "$IMGDIR/$RESTORE.qcow2"
  sudo virt-install --connect "$LV" --name "$RESTORE" --memory 2048 --vcpus 2 --import \
    --disk "path=$IMGDIR/$RESTORE.qcow2,format=qcow2,bus=virtio" \
    --network network=default,model=virtio \
    --channel unix,target_type=virtio,name=org.qemu.guest_agent.0 \
    --os-variant "$OSVAR" --graphics vnc,listen=127.0.0.1 --noautoconsole
  echo "Attendre ~45 s, puis : sudo virsh -c $LV domifaddr $RESTORE --source agent"
  ;;
*) echo "Usage : $0 clone|capture|restore" >&2; exit 2 ;;
esac
