# Traefik - Ingress Controller & Reverse Proxy

## Présentation
Traefik est un reverse-proxy et ingress controller moderne pour Kubernetes. Il assure le routage du trafic entrant, la terminaison TLS, les middlewares (authentification, rate-limiting, compression, etc.) et l'intégration dynamique avec le cluster Kubernetes.

## Architecture déployée
- **EntryPoints** : Deux points d'entrée (HTTP port 80, HTTPS port 443) avec redirection automatique HTTP→HTTPS.
- **Providers** : Kubernetes Ingress et Gateway API (support pour les deux standards).
- **TLS/Certificats** : Intégration avec cert-manager pour la gestion automatique des certificats (Let's Encrypt, wildcard custom).
- **External DNS** : Intégration avec external-dns pour l'enregistrement automatique DNS des services exposés.
- **Plugins/Middlewares** : Support expérimental de plugins (CrowdSec bouncer, OIDC auth, Open Policy Agent, correlation-id).
- **Dashboard** : Dashboard sécurisé avec authentification basique (voir secrets dans values.yaml).

## Points techniques clés

### EntryPoints & Routing
- **web** (port 80) : Redirige tout trafic vers websecure (HTTPS).
- **websecure** (port 443) : Écoute sur la VIP MetalLB (192.0.2.99).
- **IngressRoute** vs **HTTPRoute** : IngressRoute est natif Traefik (CRD) ; HTTPRoute suit le standard Gateway API.

### Sécurité & Authentification
- **BasicAuth Dashboard** : Credentials stockés en Secret Kubernetes (à rotationner régulièrement).
- **OIDC Middleware** : Authentification via Authentik (traefik-oidc-auth plugin).
- **CrowdSec Integration** : Plugin de sécurité pour la détection/mitigation d'attaques.
- **OPA Middleware** : Évaluation des policies OPA pour l'autorisation au niveau Traefik.

### Logging & Observabilité
- **Format JSON** : Logs généraux et access logs en JSON pour l'agrégation centralisée.
- **Headers** : Logs des headers (sauf Authorization header value).
- **Prometheus** : Support des métriques Prometheus (optionnel via ServiceMonitor).

### Plugins Installés
- **crowdsec-bouncer** : v1.4.5 — Protection contre les attaques (WAF-like).
- **traefik-oidc-auth** : v0.15.0 — Authentification OpenID Connect (Authentik).
- **traefik-open-policy-agent** : v1.2.1 — Évaluation des policies OPA.
- **correlation-id** : v1.3.0 — Injection d'ID de corrélation dans les requêtes.

## Opérations & maintenance

### Ajouter une nouvelle route
1. Créer un fichier IngressRoute ou HTTPRoute dans `resources/`.
2. Définir le Host, les services backend, et les middlewares à appliquer.
3. Ajouter l'annotation `external-dns.alpha.kubernetes.io/target` pour l'enregistrement DNS automatique.
4. Si TLS : s'assurer que le certificat est disponible (émis via cert-manager).

### Ajouter un middleware
1. Créer un manifeste Middleware (ex : `oidc-mw.yaml`, `crowsec-mw.yaml`).
2. Référencer dans les routes via `middlewares: [- name: <middleware-name>]`.
3. Tester en local avec outils comme Postman ou curl.

### Upgrade Traefik
- Vérifier la compatibilité des plugins avec la nouvelle version.
- Tester les routes avant le rollout en production.
- Basculer avec ZeroDowntime (au moins 2 replicas recommandés).

### Dashboard
- Accès : `https://traefik-dc1.example.com` (authentification BasicAuth requise).
- Credentials : À récupérer du Secret `dashboard-auth-secret` dans le namespace default.
- Attention : Changer le mot de passe par défaut !

### Troubleshooting
- **Routes non trouvées** : Vérifier les matchRules (Host, Path, Headers).
- **TLS erreurs** : Vérifier cert-manager et les certificats disponibles.
- **Plugin crashloop** : Vérifier la version du plugin vs Traefik version.
- **Performance** : Monitoriser les métriques Prometheus, log levels à baisser en prod.

## Références
- [Traefik Documentation](https://doc.traefik.io/)
- [IngressRoute CRD](https://doc.traefik.io/traefik/routing/providers/kubernetes-crd/)
- [Gateway API](https://doc.traefik.io/traefik/routing/providers/kubernetes-gateway/)
- [Middleware](https://doc.traefik.io/traefik/middlewares/overview/)
- [Plugins](https://plugins.traefik.io/)

---
*Ce dossier contient la configuration Helm complète de Traefik, les manifests de routage (IngressRoute, HTTPRoute) et les middlewares partagés. Adapter selon la stratégie de routage et les besoins de sécurité.*

