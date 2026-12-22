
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
