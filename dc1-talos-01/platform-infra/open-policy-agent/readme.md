
# Open Policy Agent (OPA) - Technical Overview

## Présentation
Open Policy Agent (OPA) est un moteur de policy as code utilisé pour l'application de politiques de sécurité et de conformité dans Kubernetes. Il permet de définir des règles en Rego pour contrôler l'accès, la configuration et les opérations sur le cluster.

## Architecture déployée
- **Mode serveur OPA** : OPA est déployé en tant que service (sidecar ou déploiement dédié) et expose une API REST pour l'évaluation des policies.
- **Bootstrap Policy** : Un fichier de policy Rego initial est chargé au démarrage pour garantir qu'au moins un jeu de règles de base est toujours appliqué.
- **Pas de Gatekeeper** : Ici, OPA n'est pas utilisé comme admission controller type Gatekeeper (pas de CRD Constraint/Template), mais comme moteur d'évaluation générique (ex : audit, validation custom, injection via webhook).

## Points techniques clés
- **Chargement des policies** : Les policies sont montées via ConfigMap ou volume, et rechargées automatiquement par OPA.
- **API REST** : L'API OPA est exposée en interne pour permettre l'intégration avec d'autres composants (ex : admission webhooks, CI/CD).
- **Sécurité** : L'accès à l'API OPA doit être restreint (RBAC, NetworkPolicy) pour éviter l'injection de policies non validées.
- **Observabilité** : OPA peut exporter des logs de décision et des métriques Prometheus pour l'audit et le troubleshooting.

## Opérations & maintenance
- **Ajout de policies** : Ajouter un fichier Rego dans le dossier monté, puis reloader le pod OPA si le hot-reload n'est pas activé.
- **Debug** : Utiliser l'API REST `/v1/data` pour tester les policies en direct.
- **Upgrade** : Vérifier la compatibilité des policies lors des montées de version OPA (breaking changes possibles sur Rego).

## Références
- [OPA Documentation](https://www.openpolicyagent.org/docs/latest/)
- [Rego Policy Language](https://www.openpolicyagent.org/docs/latest/policy-language/)

---
*Ce dossier contient les manifests Helm et les policies de base pour OPA. Adapter les policies selon les besoins de sécurité de votre cluster.*

