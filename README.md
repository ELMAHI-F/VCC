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
