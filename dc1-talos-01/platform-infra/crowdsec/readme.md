
**CrowdSec — Documentation technique**

- **Résumé fonctionnel :**
	- `lapi` : API centrale (Local API) qui stocke décisions/méta, fournit le dashboard et les endpoints d'administration.
	- `agent` : collecte logs (daemonset) et exécute parsers/scénarios localement.
	- `bouncers` : composants qui appliquent les décisions (ex : Traefik bouncer, envoy, iptables, etc.).

- **Architecture & déploiement :**
	- Le chart installe `lapi` (déploiement/stateful selon configuration), `agent` (DaemonSet par défaut) et options pour bouncers/dashboards.
	- La configuration est principalement pilotée via `values.yaml` (parsers, scenarios, secrets, TLS, persistence).

- **Paramètres critiques :**
	- `secrets.csLapiSecret` et `secrets.registrationToken` : tokens sensibles. Privilégiez `externalSecret` pour les fournir depuis Vault/SOPS.
	- `tls.certManager.enabled` : active la gestion TLS via `cert-manager` (recommandé en production).
	- `persistentVolume.data` : stockage persistant du LAPI (si utilisé). Configurer `storageClassName` et `size` selon SLA.

- **Sécurité & RBAC :**
	- Restreindre l'accès au secret `csLapiSecret` (RBAC) et limiter les sujets qui peuvent lire ce secret.
	- Si `auto_registration` est activé, restreindre `allowed_ranges` aux plages de pod IP du cluster.

- **Opérations & monitoring :**
	- Activez `metrics.serviceMonitor`/`podMonitor` si Prometheus est présent pour collecter `6060`.
	- Surveillez les CRON jobs de purge/rotation et l'utilisation disque si `lapi` persiste des données.

- **Mises à jour / compatibilité :**
	- Vérifier la compatibilité du chart (`Chart.yaml`) avec la version de l'image CrowdSec et les CRDs si applicables.
	- Lors d'une mise à niveau majeure, vérifier les migrations (DB) si Postgres est configuré.

- **Exemples rapides :**
	- Fournir `csLapiSecret` via ExternalSecret : configurer `externalSecret.name` dans `values.yaml`.
	- Tester des parsers locaux : montez vos fichiers de parser sous `config.parsers`.

- **Références :**
	- https://docs.crowdsec.net/
	- Helm charts : https://crowdsecurity.github.io/helm-charts


