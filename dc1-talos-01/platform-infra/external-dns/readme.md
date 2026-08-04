**External-DNS — Documentation technique**

- **Résumé fonctionnel :**
  - Surveille les Ingress, Gateway/HTTPRoute et ressources Traefik; extrait les hostnames et crée/met à jour les enregistrements DNS.
  - Supporte plusieurs providers : Gandi, BIND/RFC2136, AWS Route53, Azure DNS, etc.
  - Ici configuré pour : `gandi` (provider public), `dns11` et `dns12` (BIND internes via RFC2136/TSIG).

- **Architecture & instances :**
  - Chaque sous-dossier (`gandi/`, `dns11/`, `dns12/`) représente une instance indépendante d'external-dns avec son propre provider/configuration.
  - Chaque instance surveille les mêmes sources (Ingress/TraefikRoute) mais peut avoir des `domainFilters` différents.

- **Paramètres critiques :**
  - `provider.name` : le provider DNS cible (gandi, rfc2136, etc.).
  - `domainFilters` : restricte aux domaines spécifiés (ex. `example.com`) pour éviter les modifications non autorisées.
  - `policy` : `sync` (crée/met à jour/supprime) vs `create-only` (crée seulement) vs `upsert-only`.
  - `sources` : ressources K8s scrutées (ingress, gateway-httproute, traefik-proxy).
  - `annotationFilter` : optionnel; filtrer les Ingress par annotation spécifique (ex. `dns-external`).

- **Secrets & credentials :**
  - Chaque provider nécessite une secret spécifique (GANDI_PAT pour Gandi, RFC2136_*_TSIG_SECRET pour BIND).
  - Les secrets sont injectés via ExternalSecret depuis Vault (fichiers `secret-dns-*.yaml`).
  - Ne jamais committer les clés API en clair dans Git.

- **Sécurité & RBAC :**
  - external-dns nécessite un ClusterRole (lecture Ingress/Service, écriture TXT records internes).
  - Restreindre les secrets via RBAC; limiter la portée des pods au namespace `external-dns`.

- **Opérations & monitoring :**
  - `serviceMonitor` est activé pour Prometheus (métrique `6060`).
  - Vérifier les logs pour erreurs de synchronisation DNS (connexions au provider, TSIG invalid, etc.).
  - Coordonner le `TXT_OWNER_ID` entre instances pour éviter les conflits.

- **Multi-provider / haute disponibilité :**
  - Plusieurs instances peuvent coexister (ex. Gandi + BIND).
  - Assurer que le `registry: txt` utilise des `txtOwnerId` distincts (ex. `dc1-talos-01-external`, `dc1-talos-01-internal`).

- **Références :**
  - https://kubernetes-sigs.github.io/external-dns/
  - Provider-specific docs (Gandi API, RFC2136 pour BIND).

