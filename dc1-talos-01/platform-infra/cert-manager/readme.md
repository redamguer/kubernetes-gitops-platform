**Cert-Manager**
- **But :** : déployer et configurer `cert-manager` pour gérer les certificats TLS cluster-wide (ACME / Let's Encrypt).
- **Ce dossier contient :** : manifestes/Chart pour un `ClusterIssuer` (ex. `letsencrypt-clusterIssuer.yaml`) et les valeurs associées.
- **Secrets requis :** : un secret contenant les identifiants API du provider DNS (ex. `gandi-credentials` avec clé `pat`). Ne commitez jamais ces identifiants en clair.
- **Notes ArgoCD :** : géré via un AppSet ; les secrets doivent être injectés via SOPS/Vault/ExternalSecrets et non stockés en clair dans Git.
- **Bonnes pratiques :** : utilisez l'endpoint ACME de staging pour tester (`acme-staging-v02`) avant de basculer en production. Vérifiez la rotation des clés et la protection des secrets.
- **Références :** : cert-manager.io (docs), fournisseur DNS (Gandi) pour le solver DNS01.

