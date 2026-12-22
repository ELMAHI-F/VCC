
#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# Base image paths
UBUNTU_IMAGE="${UBUNTU_IMAGE:-$ROOT/images/ubuntu-template.qcow2}"
ROCKY_IMAGE="${ROCKY_IMAGE:-$ROOT/images/rocky-template.qcow2}"

# Check required commands
for cmd in virsh virt-install qemu-img cloud-localds python3; do
    command -v "$cmd" >/dev/null || {
        echo "Missing command: $cmd"
        exit 1
    }
done

# Check libvirt network
virsh net-start default 2>/dev/null || true
virsh net-autostart default

python3 - "$ROOT" "$UBUNTU_IMAGE" "$ROCKY_IMAGE" <<'PYTHON'
from pathlib import Path
import subprocess
import sys
import yaml

root = Path(sys.argv[1])
ubuntu_image = Path(sys.argv[2])
rocky_image = Path(sys.argv[3])

inventory = yaml.safe_load(
    (root / "inventory/vms.yaml").read_text()
)

for vm in inventory["vms"]:

    name = vm["name"]

    base_image = (
        ubuntu_image
        if vm["os_family"] == "ubuntu"
        else rocky_image
    )

    if not base_image.exists():
        raise FileNotFoundError(
            f"Base image not found: {base_image}"
        )

    output = root / "output" / name
    disk = output / f"{name}.qcow2"
    iso = output / f"{name}-seed.iso"

    output.mkdir(parents=True, exist_ok=True)

    # Skip already existing VM
    result = subprocess.run(
        ["virsh", "dominfo", name],
        capture_output=True
    )

    if result.returncode == 0:
        print(f"VM already exists: {name}")
        continue

    # Create independent disk
    subprocess.run([
        "qemu-img", "create",
        "-f", "qcow2",
        "-F", "qcow2",
        "-b", str(base_image),
        str(disk)
    ], check=True)

    # Generate NoCloud ISO
    subprocess.run([
        "cloud-localds",
        f"--network-config={output / 'network-config'}",
        str(iso),
        str(output / "user-data"),
        str(output / "meta-data")
    ], check=True)

    # Deploy VM
    subprocess.run([
        "virt-install",
        "--name", name,
        "--memory", str(vm["memory"]),
        "--vcpus", str(vm["vcpus"]),
        "--import",
        "--os-variant", "generic",
        "--disk", f"path={disk},format=qcow2",
        "--disk", f"path={iso},device=cdrom",
        "--network", "network=default",
        "--graphics", "none",
        "--noautoconsole"
    ], check=True)

    print(f"Deployed: {name}")

print("\nDeployment completed.")
PYTHON
