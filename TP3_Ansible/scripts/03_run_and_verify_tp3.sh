#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
cd "$PROJECT_ROOT"

echo "=== [1/6] Installation des collections Ansible ==="
ansible-galaxy collection install -r requirements.yml

echo "=== [2/6] Préparation des fichiers Ansible Vault ==="
VAULT_PASS_FILE="${PROJECT_ROOT}/.vault_pass"
if [ ! -f "$VAULT_PASS_FILE" ]; then
  tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32 > "$VAULT_PASS_FILE"
  chmod 600 "$VAULT_PASS_FILE"
fi

DB_VAULT="inventory/group_vars/dbservers/vault.yml"
if [ ! -f "$DB_VAULT" ]; then
  DB_PASS="$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32)"
  printf -- "---\nvault_db_password: \"%s\"\n" "$DB_PASS" > "$DB_VAULT"
  ansible-vault encrypt --vault-password-file "$VAULT_PASS_FILE" "$DB_VAULT"
fi

MINIO_VAULT="inventory/group_vars/objectstorage/vault.yml"
if [ ! -f "$MINIO_VAULT" ]; then
  MINIO_ROOT_PASS="$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32)"
  MINIO_APP_PASS="$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32)"
  printf -- "---\nvault_minio_root_password: \"%s\"\nvault_minio_app_password: \"%s\"\n" \
    "$MINIO_ROOT_PASS" "$MINIO_APP_PASS" > "$MINIO_VAULT"
  ansible-vault encrypt --vault-password-file "$VAULT_PASS_FILE" "$MINIO_VAULT"
fi

echo "=== [3/6] Test d'inventaire et ping Ansible ==="
ansible-inventory --graph
ansible all -m ping

echo "=== [4/6] Vérification syntaxique de site.yml ==="
ansible-playbook site.yml --syntax-check --vault-password-file "$VAULT_PASS_FILE"

echo "=== [5/6] Exécution 1 et Exécution 2 (idempotence) de site.yml ==="
ansible-playbook site.yml --vault-password-file "$VAULT_PASS_FILE"
ansible-playbook site.yml --vault-password-file "$VAULT_PASS_FILE"

echo "=== [6/6] Tests de bout en bout (HTTP, PostgreSQL, MinIO S3) ==="
ansible-playbook playbooks/verify.yml --vault-password-file "$VAULT_PASS_FILE"

echo "TP3 exécuté et validé avec succès !"
