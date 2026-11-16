# TP1 · KVM / QEMU / libvirt

**Master** : Big Data et Cloud Computing (BD2C) · FSAC, Faculté des Sciences Aïn Chock
**Module** : Virtualisation et Cloud Computing · **Année** : 2026/2027
**Étudiant(e)** : _à compléter_

---

## 0. Environnement

| Élément | Valeur |
|---|---|
| Hôte physique | Windows, Intel Core i5 11e gén., 7,8 Go de RAM |
| Hyperviseur de niveau 1 | VMware Workstation (virtualisation imbriquée VT-x/EPT activée) |
| Hôte KVM | Ubuntu Server 24.04 LTS (VM VMware, disque 60 Go) |
| VM invitées | Ubuntu Server 24.04.5 LTS, 2 vCPU, 2 Gio RAM, QCOW2 15 Gio, VirtIO, réseau NAT `default` |
| Connexion libvirt | `qemu:///system` |

Variables de travail (`~/tp1-kvm/env.sh`) : `VM=ubuntu-vm01`, `CLONE=ubuntu-vm02`, `RESTORE=ubuntu-restore01`, `CAPTURE=ubuntu-os-capture-v1.qcow2`, `TEMPLATE=ubuntu-template-v1.qcow2`.

---

## Partie A · Préparer l'environnement

### Exercice 1 · Vérifier la virtualisation

```bash
lscpu
grep -Eoc '(vmx|svm)' /proc/cpuinfo
lsmod | grep kvm
test -e /dev/kvm && ls -l /dev/kvm
df -h /var/lib/libvirt
```

![Exercice 1](images/c1.png)

**Relevé :**
- Architecture x86-64, processeur Intel Core i5 11e génération, `Virtualization: VT-x`, `Hypervisor vendor: VMware`.
- Compteur `vmx` = **14** (non nul), modules `kvm` et `kvm_intel` chargés, `/dev/kvm` présent.
- `/var/lib/libvirt` n'existait pas encore : l'espace est contrôlé sur `/var`.

**Signification :** `vmx` = extension Intel VT-x, `svm` = extension AMD-V. Un compteur non nul montre que les extensions sont exposées à l'OS, mais ne valide pas à lui seul le fonctionnement de KVM (d'où le contrôle de `/dev/kvm` et des modules).

**Incident résolu :** au départ le compteur valait 0. Correction : activation de *Virtualize Intel VT-x/EPT* dans VMware, désactivation de l'hyperviseur Windows (`bcdedit /set hypervisorlaunchtype off`) puis redémarrage.

### Exercice 2 · Installer et contrôler les outils

```bash
apt update
apt install -y qemu-kvm libvirt-daemon-system libvirt-clients virtinst virt-manager virt-viewer qemu-utils libguestfs-tools genisoimage
systemctl enable --now libvirtd
usermod -aG libvirt,kvm fati
```

![Installation des paquets](images/c2.png)

Les paquets `virtinst`, `libguestfs-tools` et `genisoimage` manquaient après la première installation. Ils ont été réinstallés, puis les 5 outils ont été contrôlés :

![Validation A](images/c3.png)

**Validation A :** `libvirtd` actif, `virsh list --all` répond (liste vide), `virt-install`, `virt-clone`, `qemu-img`, `virt-sysprep` et `genisoimage` sont présents.

> Remarque : le disque de l'hôte a ensuite été agrandi de 10 Go à 58 Go (`growpart`, `pvresize`, `lvextend -r`) pour contenir l'ISO et les disques des VM.

---

## Partie B · Créer et administrer une VM

### Exercice 3 · Préparer l'ISO et le réseau

![Variables et réseau default](images/c4.png)

Le réseau NAT `default` est **actif**, en **autostart** et persistant.

![Téléchargement et vérification de l'ISO](images/c5.png)

ISO Ubuntu Server 24.04.5 téléchargée, somme de contrôle vérifiée : `ubuntu.iso: OK` (3,9 Go).

**Question : pourquoi une VM derrière le NAT accède-t-elle à Internet sans être joignable depuis tout le réseau physique ?**
> Le NAT traduit les adresses privées des VM (192.168.122.0/24) vers l'adresse de l'hôte pour les connexions sortantes. Les connexions entrantes non sollicitées n'ont pas de règle de traduction vers la VM, donc elles ne l'atteignent pas.

### Exercice 4 · Installer la VM

![Commande virt-install et VM en running](images/c6.png)

VM `ubuntu-vm01` créée avec 2 vCPU, 2 048 Mio de RAM, disque QCOW2 15 Gio VirtIO, réseau VirtIO sur `default`, canal de l'agent invité et VNC limité à `127.0.0.1`. L'avertissement sur les 3 072 Mio recommandés est sans gravité (le TP impose 2 048 Mio).

Après l'installation, la VM s'est éteinte, puis a été redémarrée et a obtenu une IP DHCP :

![Redémarrage et bail DHCP](images/c7.png)

### Exercice 5 · Administrer et personnaliser la source

Dans la VM : installation de `cloud-init`, `qemu-guest-agent`, `openssh-server`, nom d'hôte `srv-source`, création du fichier témoin `/opt/tp1/version.txt`.

![Contrôles dans la VM](images/c8.png)

- Nom d'hôte `srv-source`, machine-id `2b74457fface453da731dbd52d235b62`
- IP `192.168.122.188/24` sur `enp1s0` (VirtIO, DHCP)
- Fichier témoin : `Version applicative TP1 : v1`
- Clé SSH hôte Ed25519 : `SHA256:pDVaePGInjaXV9srXXfVdDNVEwPAJS9cmhg707zO8Jw`
- Agent invité `active (running)` (l'état `static` est normal : le service est activé par le périphérique VirtIO)

Configuration enregistrée sur l'hôte :

![dominfo, domblklist, domiflist, domifaddr, dhcp-leases](images/c9.png)

Test d'arrêt et de redémarrage (la boucle attend l'arrêt effectif) :

![Arrêt et redémarrage](images/c10.png)

**Questions :**

1. **Différence entre `shutdown` et `destroy` ?**
   > `shutdown` demande un arrêt propre à l'OS invité (ACPI). `destroy` coupe la VM immédiatement, comme débrancher la prise.
2. **Pourquoi `destroy` ne signifie-t-il pas « supprimer le disque » ?**
   > Il arrête seulement l'exécution. La définition de la VM et le fichier disque restent en place.
3. **Que supprime `undefine` et que conserve-t-il ?**
   > Il supprime la définition (XML) de la VM dans libvirt. Les fichiers disque sont normalement conservés.
4. **À quoi servent les pilotes VirtIO ?**
   > Ce sont des pilotes paravirtualisés (disque, réseau) qui évitent d'émuler du matériel réel et donnent de meilleures performances.
5. **Pourquoi le XML seul ne suffit-il pas à reconstituer la VM ?**
   > Il décrit le matériel virtuel, mais pas le contenu des disques, ni la NVRAM UEFI ou l'état du TPM.

**Validation B :** VM opérationnelle, fichier témoin présent, réseau fonctionnel, configuration enregistrée (`source.xml`, 8 627 octets). ✅

---

## Partie C · Cloner et observer les identités

### Exercice 6 · Clone complet

Source arrêtée, puis clonage avec `virt-clone`. Comparaison des définitions :

![Clone créé : UUID, MAC, qemu-img info](images/c11.png)

- UUID libvirt différents : `2b74457f-…` (source) et `eda3700b-…` (clone)
- MAC différentes : `52:54:00:6b:88:be` (source) et `52:54:00:75:c1:fc` (clone)
- Le clone utilise son propre disque `ubuntu-vm02.qcow2`
- `qemu-img info` ne montre **aucun backing file** : le clone est complet et indépendant

Démarrage simultané des deux VM :

![Démarrage des deux VM et baux DHCP](images/c12.png)

Les deux VM tournent, mais **un seul bail** apparaît (MAC du clone, IP `.188`, Client ID DHCP copié depuis la source). Le serveur DHCP identifie le client par son Client ID et non par la MAC.

**Tableau d'observation :**

| Élément | Source | Clone | Identique ? | Interprétation |
|---|---|---|---|---|
| Nom de la VM dans libvirt | `ubuntu-vm01` | `ubuntu-vm02` | Différent | Gestion de la VM |
| UUID libvirt | `2b74457f-face-453d-a731-dbd52d235b62` | `eda3700b-65de-43f1-9fd8-c764ef3ef5f4` | Différent | Identité de la définition |
| Adresse MAC | `52:54:00:6b:88:be` | `52:54:00:75:c1:fc` | Différent | Identité réseau virtuelle |
| Adresse IP | `192.168.122.188` | `192.168.122.188` | Identique | Dépend du réseau et du DHCP (Client ID copié) |
| Nom d'hôte Linux | `srv-source` | `srv-source` | Identique | Identité du système invité |
| machine-id | `2b74457fface453da731dbd52d235b62` | `2b74457fface453da731dbd52d235b62` | Identique | Identité interne de l'OS |
| Empreinte SSH hôte | `SHA256:pDVaePGInjaXV9srXXfVdDNVEwPAJS9cmhg707zO8Jw` | `SHA256:pDVaePGInjaXV9srXXfVdDNVEwPAJS9cmhg707zO8Jw` | Identique | Identité cryptographique du serveur |
| `/opt/tp1/version.txt` | `v1` | `v1` | Identique | Contenu copié |

**Preuve d'indépendance des disques :** `clone.txt` créé dans le clone uniquement, puis test dans la source :

![Disques indépendants](images/c13.png)

**Questions :**

1. **Pourquoi une nouvelle MAC mais le même machine-id ?**
   > `virt-clone` change les identifiants gérés par libvirt (UUID, MAC) mais copie le disque tel quel, donc `/etc/machine-id` reste identique.
2. **Risques de la duplication des clés SSH hôte ?**
   > Les serveurs deviennent indiscernables : si une clé fuit, un attaquant peut usurper tous les serveurs qui la partagent, et les clients ne détectent rien.
3. **Pourquoi isoler un clone de production avant de le démarrer ?**
   > Il garde les mêmes identités, nom, IP/DHCP et éventuels secrets : conflits réseau et risque de se connecter à des services réels.
4. **Pourquoi un clone complet n'est-il pas un template ?**
   > C'est une copie exacte, non généralisée. Un template est nettoyé (machine-id, clés SSH, traces) pour que chaque instance reçoive sa propre identité.

**Validation C :** clone démarrable, disque indépendant, identités dupliquées diagnostiquées. ✅

---

## Partie D · Créer et réutiliser une image d'OS

### Exercice 7 · Capturer le système installé (image n°1)

Source arrêtée (arrêt effectif confirmé), puis conversion vers un nouveau fichier :

```bash
qemu-img convert -p -f qcow2 -O qcow2 "$DISK" "$CAPTURE"
qemu-img info "$CAPTURE"
qemu-img check -f qcow2 "$CAPTURE"
```

![Capture de l'OS](images/c14.png)

- Fichier `ubuntu-os-capture-v1.qcow2`, format qcow2, 15 Gio virtuels, 3,58 Gio réels
- `No errors were found on the image.`
- SHA256 : `7a6ff9b9f1d87cc1e745d34b133ee3122977b6cc5bccb08185e351ae7deb64d5`
- Firmware : BIOS (aucun `firmware` ni `loader` dans le XML de la source)

**Fiche d'image :**

| Champ | Valeur |
|---|---|
| Distribution | Ubuntu Server 24.04.5 LTS, x86-64 |
| Date | 2026-11-15 |
| Version | capture-v1 |
| Format / capacité | qcow2, 15 GiB |
| Logiciels | openssh-server, cloud-init, qemu-guest-agent |
| Rôle | image d'archive de la VM source, test de réimportation |
| Firmware / matériel | BIOS, disque VirtIO (vda), réseau NAT `default` VirtIO, DHCP |
| Statut | **capture non généralisée** (machine-id et clés SSH hôte conservés) |
| Comptes et données | compte pédagogique `srv`, fichier témoin `/opt/tp1/version.txt` |
| Réimportation | `qemu-img convert` vers un nouveau disque, puis `virt-install --import` |

> Le contrôle structurel et la somme de contrôle ne prouvent pas que le système démarre : le test de réimportation est obligatoire.

### Exercice 8 · Réimporter et tester

Copie de travail `ubuntu-restore01.qcow2` créée depuis la capture (l'image d'archive n'est jamais démarrée directement), puis VM créée avec `virt-install --import`.

![Contenu de la VM réimportée](images/c15.png)

La VM démarre sans installation interactive : Ubuntu 24.04.5 LTS, fichier témoin `Version applicative TP1 : v1` retrouvé, hostname `srv-source` et machine-id identiques à la source (image non généralisée), pas de `clone.txt`.

**Questions :**

1. **Pourquoi `--import` remplace-t-il une installation depuis ISO ?**
   > Le disque contient déjà un système installé : `--import` crée seulement la définition de la VM autour de ce disque, sans ISO ni installeur.
2. **Pourquoi est-ce une image d'OS, contrairement à un QCOW2 vide ?**
   > Elle contient le système installé, sa configuration et le fichier témoin. Un QCOW2 vide n'a que de l'espace.
3. **Éléments nécessaires avec plusieurs disques, une NVRAM UEFI ou un TPM ?**
   > Tous les disques, le fichier NVRAM (variables UEFI), l'état du TPM et le XML décrivant firmware et matériel.
4. **Pourquoi ne pas lancer plusieurs copies non généralisées comme serveurs de production ?**
   > Elles partagent machine-id, clés SSH hôte et Client ID DHCP : conflits réseau, serveurs indiscernables, risque d'usurpation.

**Validation D :** image créée, contrôlée, documentée et testée par démarrage d'une nouvelle VM. ✅

---

## Partie E · Construire un template généralisé

### Exercice 9 · Préparer le socle commun (dans la VM source)

Contrôles puis configuration de cloud-init (source de données NoCloud) :

![Contrôles et configuration cloud-init](images/c16.png)

- cloud-init 26.2, agent invité et ssh `active`
- Le fichier `/etc/cloud/cloud-init.disabled` existait : il a été supprimé (`rm -f`)
- Fichier `/etc/cloud/cloud.cfg.d/99-z-tp.cfg` créé (`datasource_list: [ NoCloud, None ]`, `ssh_deletekeys: true`, etc.)
- `cloud-init clean --help` confirme la présence de `--logs` et `--seed`
- Le `cat /etc/netplan/*.yaml` a été refusé sans `sudo` (`Permission denied`) : à relancer avec `sudo` pour contrôler le DHCP sans MAC imposée

Puis `cloud-init clean --logs --seed` et `poweroff`. La source n'est plus redémarrée ensuite.

### Généraliser une copie, jamais l'original

La source est arrêtée (`shut off`), le disque est copié vers `$TEMPLATE`, puis `virt-sysprep` est appliqué **à la copie** :

![virt-sysprep sur le template](images/c17.png)

Les 6 opérations ont été exécutées (`bash-history`, `logfiles`, `machine-id`, `ssh-hostkeys`, `tmp-files`, `udev-persistent-net`), suivies de `No errors were found on the image.` (`ubuntu-template-v1.qcow2`, 15 Gio virtuels, 2,99 Gio réels).

**Fiche template-v1 et fichiers produits :**

![Fiche du template et liste des images](images/c18.png)

| Champ | Valeur |
|---|---|
| OS | Ubuntu Server 24.04.5 LTS, x86-64 |
| Date | 2026-11-16 |
| Logiciels communs | openssh-server, cloud-init, qemu-guest-agent |
| Matériel attendu | BIOS, disque VirtIO (vda), réseau VirtIO sur NAT `default`, 2 vCPU, 2 Gio |
| Nettoyage | `virt-sysprep` (6 opérations) + `cloud-init clean --logs --seed` |
| Comptes conservés | compte pédagogique `srv` (accès console), diffusion limitée au laboratoire |
| Premier démarrage | nom d'hôte, clés SSH hôte et machine-id régénérés, NoCloud |
| SHA256 | `ccb4400ac0cefaebc6007003a629ad36d27bc4464778aae2ca3020247243905c` |

**Interprétation du nettoyage :**

- `machine-id` : retire l'identité du système pour qu'elle soit régénérée au démarrage.
- `ssh-hostkeys` : retire les clés SSH hôte pour que chaque instance génère les siennes.
- `udev-persistent-net` : nettoie d'anciennes associations réseau, sans garantir le nettoyage de Netplan ou NetworkManager.
- `logfiles`, `tmp-files`, `bash-history` : retirent des traces sélectionnées.

**Limite :** cette liste n'efface pas tous les comptes, mots de passe, clés utilisateur ou secrets applicatifs. Le template reste un artefact de laboratoire tant qu'il n'a pas été audité. Il ne doit jamais servir de disque inscriptible : une nouvelle version se prépare dans une VM de construction, puis est arrêtée, nettoyée, exportée et testée.

---

## Synthèse des images produites

| Image | Fichier | Généralisée ? | SHA256 |
|---|---|---|---|
| Capture d'OS | `ubuntu-os-capture-v1.qcow2` | Non | `7a6ff9b9…64d5` |
| Template | `ubuntu-template-v1.qcow2` | Oui (`virt-sysprep`) | `ccb4400a…905c` |

**Validation E :** référence distincte de la source, nettoyée et versionnée. Test de déploiement du template : _à compléter (deux VM issues du template, avec machine-id et clés SSH différents)_.
