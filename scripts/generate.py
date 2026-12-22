
from pathlib import Path

import yaml
from jinja2 import Environment, FileSystemLoader, StrictUndefined


ROOT = Path(__file__).resolve().parent.parent

# Load inventory
inventory = yaml.safe_load(
    (ROOT / "inventory/vms.yaml").read_text()
)

# Configure Jinja2
env = Environment(
    loader=FileSystemLoader(ROOT / "templates"),
    undefined=StrictUndefined,
    autoescape=False
)

user_template = env.get_template("user-data.j2")
network_template = env.get_template("network-config.j2")

# Read SSH public key
key_path = Path.home() / ".ssh/bd2c_tp2.pub"

if not key_path.exists():
    raise FileNotFoundError(f"SSH key not found: {key_path}")

ssh_public_key = key_path.read_text().strip()

# Generate configuration for each VM
for vm in inventory["vms"]:

    profile_path = ROOT / "profiles" / f"{vm['profile']}.yaml"

    if not profile_path.exists():
        raise FileNotFoundError(profile_path)

    profile = yaml.safe_load(profile_path.read_text())

    if not profile or not profile.get("packages"):
        raise ValueError(
            f"Profile {vm['profile']} must contain packages"
        )

    context = {
        **vm,
        **profile,
        "ssh_public_key": ssh_public_key
    }

    target = ROOT / "output" / vm["name"]
    target.mkdir(parents=True, exist_ok=True)

    # Generate user-data
    user_data = user_template.render(**context)

    # Generate meta-data
    meta_data = (
        f"instance-id: iid-{vm['name']}\n"
        f"local-hostname: {vm['hostname']}\n"
    )

    # Generate network-config
    network_config = network_template.render()

    (target / "user-data").write_text(user_data)
    (target / "meta-data").write_text(meta_data)
    (target / "network-config").write_text(network_config)

    print(f"Generated: {target}")

# Save first VM configuration as reference
first = ROOT / "output" / inventory["vms"][0]["name"]

(ROOT / "cloud-init/user-data.yaml").write_text(
    (first / "user-data").read_text()
)

(ROOT / "cloud-init/meta-data.yaml").write_text(
    (first / "meta-data").read_text()
)

(ROOT / "cloud-init/network-config.yaml").write_text(
    (first / "network-config").read_text()
)

print("\nAll VM configurations generated successfully.")
