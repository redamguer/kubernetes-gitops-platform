**External-Secrets Operator (ESO) — Documentation technique**

- **Résumé fonctionnel :**
  - Opérateur K8s qui synchronise des secrets depuis des backends externes (Vault, AWS Secrets Manager, etc.) vers des secrets K8s.
  - Ressources clés : `ExternalSecret` (CR pour mapper un secret distant), `SecretStore`/`ClusterSecretStore` (définit le backend et l'authentification).
  - Ici : `ESO` + `Vault` comme backend centralisé.

- **Architecture :**
  - `eso/` : déploie le contrôleur ESO (2 réplicas, HA avec `leaderElect`, monitoring Prometheus/Grafana).
  - `vault/` : déploie Vault (stockage des secrets centralisé).
  - `resources/` : configurations d'auth (ServiceAccount, ClusterRoleBinding, ClusterSecretStore pour Vault).

- **Flux d'authentification :**
  - ESO (pod) utilise Kubernetes auth vers Vault (rôle `eso-role` sur mount `kubernetes`).
  - Le ServiceAccount `vault-auth` (kube-system) possède `system:auth-delegator` pour déléguer l'authentification.
  - Vault valide le JWT K8s et délivre un token Vault à l'opérateur.

- **ClusterSecretStore :**
  - `vault-backend` : pointeur vers Vault (`http://external-secrets-vault.external-secrets:8200`).
  - Path `kv` : KV v2 secrets engine (format : `secret_path` = clé, avec `property` pour extraire sous-clés).
  - Auth kubernetes : mountPath `kubernetes`, rôle `eso-role`.

- **Opérations & monitoring :**
  - `serviceMonitor` actif (Prometheus scrape sur port 8080).
  - `grafanaDashboard` activé (visualisation de l'état ESO via Grafana).
  - `leaderElect` avec 2 réplicas : élu un leader pour éviter les conflits de synchronisation.

- **Sécurité & RBAC :**
  - Limiter l'accès au `ClusterSecretStore` : seuls les ExternalSecret autorisés peuvent l'utiliser.
  - Vault : configurer les rôles (policies) pour limiter les chemins accessibles par l'opérateur.
  - Secrets résultants : appliquer RBAC pour restreindre l'accès aux pods qui en ont besoin.

- **Considérations de déploiement :**
  - Vault doit être accessible depuis le cluster (réseau, DNS, TLS si requis).
  - Les ExternalSecret sont réconciliés continuellement ; configurer `refreshInterval` selon les besoins (voir `external-dns`, `cert-manager`).
  - Gestion des droits : Vault role `eso-role` doit avoir policy permettant lecture des chemins utilisés.

- **Références :**
  - https://external-secrets.io/
  - https://www.vaultproject.io/docs (Kubernetes auth method)

