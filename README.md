<<<<<<< HEAD

# TP2 - Cloud-Init | Multi-VM Automation

## Overview

This project automates the generation and deployment of
three virtual machines using Cloud-Init, YAML and Jinja2.

The infrastructure contains three VMs:

- **vm_web**: Web server using Nginx.
- **vm_db**: Database server using PostgreSQL.
- **vm_admin**: Administration server with system tools.

## Project Architecture

```text
TP2-CloudInit/
├── cloud-init/
├── profiles/
├── templates/
├── inventory/
├── scripts/
├── output/
└── README.md
```

## Technologies

- Cloud-Init
- Jinja2
- Python 3
- PyYAML
- KVM / QEMU
- Libvirt
- NoCloud
- QCOW2

## Installation

Create a Python virtual environment:

```bash
python3 -m venv .venv
source .venv/bin/activate
```

Install dependencies:

```bash
pip install Jinja2 PyYAML
```

Install virtualization tools:

```bash
sudo apt install cloud-image-utils \
libvirt-daemon-system libvirt-clients \
virtinst qemu-utils
```

## SSH Configuration

Generate an SSH key if necessary:

```bash
ssh-keygen -t ed25519 \
-f ~/.ssh/bd2c_tp2
```

The public key is used by the generator:

```text
~/.ssh/bd2c_tp2.pub
```

## Configuration Generation

Run:

```bash
python scripts/generate.py
```

The script reads the inventory, loads the
corresponding profiles and renders the Jinja2 templates.

Generated files are stored in `output/`.

## VM Deployment

Provide the Ubuntu and Rocky Linux base images.

Default expected paths:

```text
images/
├── ubuntu-template.qcow2
└── rocky-template.qcow2
```

Run:

```bash
bash scripts/deploy.sh
```

Alternative image paths can be supplied:

```bash
UBUNTU_IMAGE=/path/ubuntu.qcow2 \
ROCKY_IMAGE=/path/rocky.qcow2 \
bash scripts/deploy.sh
```

## Verification

List virtual machines:

```bash
virsh list --all
```

Check DHCP leases:

```bash
virsh net-dhcp-leases default
```

Check generated configurations:

```bash
find output -type f | sort
```

## Project Objective

Demonstrate automated multi-VM provisioning
using reusable templates, YAML inventory,
role-based configuration and Cloud-Init.
=======
# TP1 · KVM / QEMU / libvirt

Master BD2C · FSAC · Module Virtualisation et Cloud Computing · 2026/2027
Étudiant(e) : _à compléter_

Hôte : Ubuntu 24.04 (VM VMware, virtualisation imbriquée). VM invitées : Ubuntu Server 24.04.5, 2 vCPU, 2 Gio, QCOW2 15 Gio, VirtIO, NAT `default`.

## Contenu

| Chemin | Rôle |
|---|---|
| `scripts/install_kvm.sh` | Vérifie VT-x et installe KVM/libvirt (Ex. 1-2) |
| `scripts/create_vm.sh` | Télécharge l'ISO, crée la VM source (Ex. 3-4) |
| `scripts/inside_vm.sh` | À lancer dans la VM : `setup` (Ex. 5) et `template` (Ex. 9) |
| `scripts/clone_vm.sh` | `clone` (Ex. 6), `capture` (Ex. 7), `restore` (Ex. 8) |
| `scripts/template_vm.sh` | `build` (template) et `deploy` (test, Validation E) (Ex. 9) |
| `scripts/package_images.sh` | Compresse et découpe les images pour publication |
| `images/` | Liens et SHA256 des images (voir `images/README.md`) |
| `docs/RAPPORT.md` | Rapport complet : captures et réponses aux questions |

## Ordre d'exécution

Sur l'hôte :
```bash
git clone <url-du-repo> && cd <repo>
bash scripts/install_kvm.sh          # puis se reconnecter
bash scripts/create_vm.sh            # ou --text pour installer en console
```
Installer Ubuntu (hostname `srv-source`, OpenSSH coché), puis, **dans la VM** :
```bash
bash inside_vm.sh setup              # (copier scripts/inside_vm.sh dans la VM)
```
De nouveau sur l'hôte :
```bash
bash scripts/clone_vm.sh clone       # clone complet, comparer les identités
bash scripts/clone_vm.sh capture     # image n°1 : capture non généralisée
bash scripts/clone_vm.sh restore     # réimport et test
```
Dans la VM source (seule allumée) :
```bash
bash inside_vm.sh template           # prépare cloud-init puis éteint
```
Sur l'hôte :
```bash
bash scripts/template_vm.sh build    # image n°2 : template généralisé
bash scripts/template_vm.sh deploy   # test : machine-id et clés SSH différents
```

Chaque script refuse d'écraser un fichier existant et attend l'arrêt effectif des VM avant de copier un disque.

## Images produites

| Image | Généralisée | SHA256 |
|---|---|---|
| `ubuntu-os-capture-v1.qcow2` | non | `7a6ff9b9…64d5` |
| `ubuntu-template-v1.qcow2` | oui (`virt-sysprep`) | `ccb4400a…905c` |

Liens de téléchargement et vérification : [`images/README.md`](images/README.md).

## Résultats clés

- **Clone** : UUID et MAC différents ; machine-id, clés SSH hôte et IP identiques (identités dupliquées) ; disques indépendants.
- **Capture** : démarre avec `--import` et retrouve le fichier témoin.
- **Template** : machine-id et clés SSH hôte supprimés, régénérés au premier démarrage.

Rapport détaillé avec captures : [`docs/RAPPORT.md`](docs/RAPPORT.md).
>>>>>>> origin/TP1_KVM
