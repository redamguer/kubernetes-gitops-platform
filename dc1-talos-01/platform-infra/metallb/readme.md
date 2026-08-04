**MetalLB — Documentation technique**

- **Résumé fonctionnel :**
  - Fournit un LoadBalancer pour les Services type `LoadBalancer` sur bare-metal (L2 ou BGP).
  - Alloue des IPs depuis un pool configuré et les annonce aux équipements réseau (switchs, routeurs).

- **Architecture :**
  - `metallb-native.yaml` : manifests complets (CRDs, controller, speaker DaemonSet, RBAC).
  - `bgp-config.yaml` : configuration opérationnelle (pools IP, pairs BGP, profils BFD).

- **Modes de fonctionnement :**
  - **L2** (Layer 2) : parle ARP pour annoncer les IPs. Simple, pas besoin de router.
  - **BGP** : annonce via BGP vers les pairs (ex. Firewall 1, Firewall 2). Scalable, meilleur support du failover.
  - Ici : **BGP** avec 2 peers (Firewall 1 & Firewall 2) en ASN 64513 -> 65010/65020.

- **Ressources MetalLB :**
  - `IPAddressPool` : plage IP(s) à distribuer (ex. `192.0.2.40-192.0.2.99`).
  - `L2Advertisement` / `BGPAdvertisement` : comment annoncer les IPs (L2 ou BGP).
  - `BGPPeer` : configuration des pairs BGP (ASN, adresse IP, profil BFD).
  - `BFDProfile` : paramètres BFD pour détecter les défaillances de liens (failover rapide).

- **Paramètres critiques :**
  - **Pool IP** : vérifier qu'aucune IP ne rentre en conflit ; documenter la plage réservée.
  - **BGP ASN** : `myASN` (K8s) doit être différent des `peerASN` (équipements réseau).
  - **Peers** : adresses IP + ASN des routeurs/équipements (Firewall 1, Firewall 2, etc.).
  - **BFD** : détecte défaillances de liens ; tuner `receiveInterval`, `transmitInterval`, `detectMultiplier` selon besoin (bande passante, latence).

- **Opérations & monitoring :**
  - Vérifier les logs du controller et des speakers (DaemonSet).
  - Monitorer l'allocation d'IP : `kubectl get ipaddresspool -n metallb-system`.
  - Valider la connectivité BGP : `kubectl get bgppeer -n metallb-system` (status should show connection established).
  - Tests : créer un Service `type: LoadBalancer` et vérifier qu'une IP est assignée et accessible.

- **Sécurité & réseau :**
  - MetalLB speaker (DaemonSet) a besoin de privilèges élevés (manage ARP/BGP).
  - Limiter l'accès réseau : seuls les pairs BGP configurés peuvent communiquer.
  - Valider les routes / règles firewall vers les équipements réseau (port BGP 179).

- **Mises à jour / versions :**
  - Les CRDs sont fournies dans `metallb-native.yaml` ; vérifier les dépendances de version.
  - Lors d'une mise à jour, vérifier la compatibilité des ressources (ex. `BGPPeer` v1beta1 vs v1beta2).

- **Références :**
  - https://metallb.universe.tf/
  - BGP concepts, BFD RFC (RFC 5880).

