## Dossier Talos - DC1-TALOS-01

Ce dossier contient la configuration Talos pour le cluster `DC1-TALOS-01`.

Fichiers importants :
- `talconfig.yaml` : configuration principale du cluster (versions, nodes, patches, schémas).
- `talsecret.sops.yaml` : secrets chiffrés avec `sops` (ne pas modifier en clair).
- `patches/` : patches Talos appliqués aux machines (common, controlplane, worker).
- `.sops.yaml` : règles SOPS pour le chiffrement/déchiffrement.

Usage rapide :

- Valider la syntaxe YAML :
```bash
yq e '.' talconfig.yaml >/dev/null
```
- Déchiffrer les secrets (si vous avez la clé age) :
```bash
sops -d talsecret.sops.yaml > talsecret.yaml
```
- Générer/inspecter la config Talos (exemple) :
```bash
# dépend de talosctl et de la structure de votre toolchain
# talosctl gen config ... (ou autre commande selon votre workflow)
```

Notes :
- Ne commitez pas de secrets en clair. Utilisez `sops` + la clé `age` configurée dans `.sops.yaml`.
- Les patches dans `patches/` sont inclus via `@./patches/*.yaml` dans `talconfig.yaml`.

