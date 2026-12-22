# TP N°3 — Ansible : Automatisation et industrialisation FSACCloud

Dépôt GitHub/GitLab pour le **TP N°3 (Ansible)** du module *Virtualisation & Cloud Computing* (Master BD2C — S3, FSAC).  
Ce projet déploie de manière idempotente et reproductible l'infrastructure **FSACCloud** (Nginx, PostgreSQL, MinIO S3) sur des VM KVM/libvirt initialisées via Cloud-Init (TP1 & TP2).

> **Sécurité & Git** : Aucun secret en clair, aucune image QCOW2/ISO, et aucun binaire (`minio`, `mc`) ne sont versionnés dans ce dépôt (voir `.gitignore`).

---

## 1. Architecture & Environnement

| Machine / Rôle | Hostname | OS | Interface | IP | Groupe Ansible |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Contrôleur Ansible / Hôte KVM | `kvm-host` | Ubuntu 24.04 LTS | `ens33` / `virbr0` | `192.168.47.129` / `192.168.122.1` | — |
| Serveur Web (Nginx) | `web01` | Ubuntu 24.04 LTS | `enp1s0` | `192.168.122.101` | `webservers`, `ubuntu_nodes` |
| Base de données (PostgreSQL) | `db01` | Rocky Linux 9 | `enp1s0` | `192.168.122.102` | `dbservers`, `rocky_nodes` |
| Stockage objet S3 (MinIO) | `s301` | Ubuntu 24.04 LTS | `enp1s0` | `192.168.122.103` | `objectstorage`, `ubuntu_nodes` |

---

## 2. Arborescence du projet

```text
TP3_Ansible/
├── .gitignore
├── README.md
├── ansible.cfg
├── requirements.yml
├── site.yml
├── inventory/
│   ├── hosts.ini
│   ├── hosts.yml
│   ├── group_vars/
│   │   ├── all/main.yml
│   │   ├── webservers.yml
│   │   ├── dbservers/
│   │   │   ├── main.yml
│   │   │   └── vault.yml.example
│   │   └── objectstorage/
│   │       ├── main.yml
│   │       └── vault.yml.example
│   └── host_vars/
│       └── web01.yml
├── playbooks/
│   ├── common.yml
│   ├── facts.yml
│   ├── multiplatform.yml
│   ├── loops.yml
│   ├── web.yml
│   ├── database.yml
│   └── verify.yml
├── templates/
│   ├── index.html.j2
│   └── nginx.conf.j2
├── roles/
│   ├── common/{defaults,tasks}/main.yml
│   ├── nginx/{defaults,handlers,tasks,templates}/
│   ├── postgresql/{defaults,handlers,tasks}/
│   └── minio/{defaults,handlers,tasks,templates,files/.gitkeep}/
└── scripts/
    ├── 01_check_host_and_tp2.sh
    ├── 02_provision_tp3_vms.sh
    └── 03_run_and_verify_tp3.sh
```

---

## 3. Démarrage rapide (depuis l'hôte KVM Ubuntu)

1. **Cloner / copier le dépôt sur l'hôte KVM** (`192.168.47.129`) :
   ```bash
   git clone <URL_DU_DEPOT> tp03-ansible
   cd tp03-ansible
   chmod +x scripts/*.sh
   ```

2. **Vérifier les prérequis hôte, images TP1/TP2, clé SSH et binaires MinIO** :
   ```bash
   ./scripts/01_check_host_and_tp2.sh
   ```

3. **Provisionner les 3 VM (`web01`, `db01`, `s301`) avec Cloud-Init et IP statiques** *(résout les collisions DHCP de type `.188` liées au `machine-id`)* :
   ```bash
   ./scripts/02_provision_tp3_vms.sh
   ```

4. **Installer les collections, chiffrer les Vaults, déployer `site.yml` (×2 pour idempotence) et exécuter les tests** :
   ```bash
   ./scripts/03_run_and_verify_tp3.sh
   ```

---

## 4. Commandes utiles (Exercices 1 à 13)

```bash
# Inventaire & connectivité
ansible-inventory --graph
ansible all -m ping

# Commandes ad hoc (Ex 3)
ansible all -m command -a "hostname"
ansible all -m setup -a "filter=ansible_distribution*"

# Playbooks pédagogiques (Ex 4 à 9)
ansible-playbook playbooks/common.yml --syntax-check
ansible-playbook playbooks/common.yml --check --diff
ansible-playbook playbooks/common.yml
ansible-playbook playbooks/facts.yml
ansible-playbook playbooks/multiplatform.yml
ansible-playbook playbooks/loops.yml
ansible-playbook playbooks/web.yml

# Déploiement complet & vérification (Ex 10 à 13)
ansible-galaxy collection install -r requirements.yml
ansible-playbook site.yml --ask-vault-pass
ansible-playbook playbooks/verify.yml --ask-vault-pass
```

---

## 5. Réponses aux questions de compréhension

- **Pourquoi aucun agent Ansible ? Pourquoi Python et SSH ?**  
  Ansible est *agentless* : il utilise SSH (déjà présent et sécurisé sur Linux) comme transport et exécute des modules Python temporaires sur la cible avant de les supprimer, évitant ainsi de maintenir un démon sur chaque nœud.
- **Le ping Ansible utilise-t-il ICMP ? Différence entre groupe et hôte ?**  
  Non, `ansible -m ping` teste la connexion SSH, l'authentification et la présence de Python sur la cible. Un *hôte* est une machine individuelle ; un *groupe* rassemble plusieurs hôtes pour appliquer des variables ou des playbooks communs.
- **Différence entre `command`, `package` et `file` ?**  
  `command` exécute un binaire brut sans shell (non idempotent par défaut) ; `package` gère les paquets de manière abstraite selon l'OS (`apt`/`dnf`) et idempotente ; `file` gère l'état des fichiers, répertoires et permissions.
- **Différence entre `play` et `task` ? Que signifie `become` ?**  
  Un *play* associe un groupe d'hôtes à une liste de *tasks* (tâches élémentaires appelant un module). `become: true` active l'élévation de privilèges (`sudo`) pour exécuter les tâches en tant que `root` ou un autre utilisateur (`become_user`).
- **Différence entre variable et fact ? Pourquoi externaliser ?**  
  Une *variable* est définie par l'utilisateur (`group_vars`, `host_vars`, `defaults`), tandis qu'un *fact* est collecté dynamiquement sur la cible (`setup`). Externaliser sépare le code générique des données d'environnement.
- **Pourquoi `when` et `loop` ?**  
  `when` conditionne l'exécution d'une tâche (ex. selon `ansible_facts['os_family']`) ; `loop` itère une même tâche sur une liste d'éléments via `{{ item }}`.
- **Différence entre `started` et `enabled` ?**  
  `state: started` démarre le service immédiatement ; `enabled: true` configure son démarrage automatique au boot du système.
- **Pourquoi `template` plutôt que `copy` ?**  
  `template` interprète les expressions Jinja2 (`{{ var }}`, boucles, conditions) avant de copier le fichier, alors que `copy` transfère un fichier statique tel quel.
- **Pourquoi ne pas redémarrer systématiquement un service ?**  
  Pour éviter les coupures de service inutiles et respecter l'idempotence : les *handlers* ne rechargent/redémarrent le service qu'en cas de changement effectif (`changed`), après validation (`nginx -t`).
- **Pourquoi `defaults` plutôt que `vars` dans un rôle ?**  
  `defaults/main.yml` a la priorité la plus faible, permettant de surcharger facilement les paramètres dans `group_vars` ou `host_vars` sans modifier le rôle.
- **Pourquoi ne pas utiliser `postgres` pour une application ? Pourquoi Vault et `no_log` ?**  
  Le compte `postgres` est super-administrateur (principe du moindre privilège : on crée `fsacapp` limité). `ansible-vault` chiffre les secrets au repos dans Git, et `no_log: true` empêche leur fuite dans les journaux d'exécution.
- **Stockage objet vs stockage bloc / rôle des buckets, politiques S3 et `mc` / haute disponibilité ?**  
  Le stockage objet gère des données non structurées via HTTP/S3 avec métadonnées, contrairement au stockage bloc (disque brut). Les buckets isolent les espaces de noms, les politiques S3 contrôlent les droits par préfixe/action, et `mc` administre MinIO en CLI. Un serveur mono-nœud reste un point de défaillance unique (SPOF) : la haute disponibilité nécessite un cluster multi-nœuds avec *erasure coding* et TLS.
- **Intégration GitLab CI/CD et Terraform ?**  
  Terraform provisionne l'infrastructure (VM, réseaux, disques) et génère l'inventaire dynamique ; GitLab CI/CD exécute ensuite `ansible-lint`, `--syntax-check` et `ansible-playbook site.yml` automatiquement à chaque commit/tag.
