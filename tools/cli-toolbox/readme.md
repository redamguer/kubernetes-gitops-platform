# K8s CLI Toolbox

Cette image Docker fournie un environnement CLI complet pour opérer des clusters Kubernetes et des outils liés (Talos, Cilium, Velero, ArgoCD, etc.). Elle crée un utilisateur `dev` avec `zsh` et monte un dossier de configuration persistant.

**Inclut (extrait du Dockerfile)** : `kubectl`, `helm`, `k9s`, `argocd`, `kubectx`/`kubens`, `talosctl`, `omnictl`, `cilium` CLI, `velero`, `hubble`, `talhelper`, `krew` (+ plugins `rook-ceph`, `oidc-login`, `sniff`), `gosu`.

**Caractéristiques principales**
- **Utilisateur non-root** : `dev` (variables build-time `PUID`, `PGID`).
- **Locale par défaut** : `fr_FR.UTF-8`.
- **Points de montage persistants** :
  - ` /config` (configuration et `KUBECONFIG`) 
  - `/home/dev/.kube/cache/oidc-login` (cache OIDC)
  - `/home/dev/.talos/keys` (clés Talos)
  - `/home/dev/data` (données utilisateur / historique zsh)
- **Entrypoint** : `entrypoint.sh` ajuste droits, applique `HOST_UID`/`HOST_GID` si fournis et démarre `zsh` en tant qu'utilisateur `dev`.

## Build

Par défaut, l'image utilise des versions définies comme `ARG` dans le `dockerfile`. Vous pouvez les surcharger lors du build.

Exemples :

PowerShell:

```powershell
docker build --build-arg KUBECTL_VERSION=v1.33.4 -t k8s-cli-toolbox:latest .
```

Bash:

```bash
docker build --build-arg KUBECTL_VERSION=v1.33.4 -t k8s-cli-toolbox:latest .
```

Variables utiles (exemples) : `KUBECTL_VERSION`, `HELM_VERSION`, `TALOSCTL_VERSION`, `OMNICTL_VERSION`, `K9S_VERSION`, etc.

## Préparer l'environnement local

1. Créez un dossier `config` pour y mettre vos fichiers de configuration : `kubeconfig`, `talosconfig`, `omnictl` si besoin.

```bash
mkdir -p config
mkdir -p home
```

2. Si vous utilisez OIDC et devez insérer des options dans le `kubeconfig`, adaptez-les. Exemple (PowerShell) pour ajouter les flags d'authentification interactive :

```powershell
(Get-Content .\config\kubeconfig) | ForEach-Object { $_; if ($_ -match '--oidc-extra-scope=cluster:') { '       - --grant-type=authcode-keyboard'; '       - --oidc-redirect-url=urn:ietf:wg:oauth:2.0:oob' } } | Set-Content .\config\kubeconfig
```

Sur Linux, l'exemple `sed` présent dans l'ancien README peut être adapté selon vos besoins.

## Exécuter le conteneur

Commandes recommandées :

Bash / Linux:

```bash
docker run --rm -it \
  -v "${PWD}/home:/home/dev/data" \
  -v "${PWD}/config:/config" \
  -v oidc-cache:/home/dev/.kube/cache/oidc-login \
  -v talos-keys:/home/dev/.talos/keys \
  k8s-cli-toolbox:latest
```

PowerShell (Windows) :

```powershell
docker run --rm -it `
  -v ${PWD}/home:/home/dev/data `
  -v ${PWD}/config:/config `
  -v oidc-cache:/home/dev/.kube/cache/oidc-login `
  -v talos-keys:/home/dev/.talos/keys `
  k8s-cli-toolbox:latest
```

Notes :
- Les volumes `oidc-cache` et `talos-keys` dans les examples sont des volumes Docker nommés pour conserver respectivement le cache OIDC et les clés Talos.
- Le conteneur démarre dans un shell `zsh` pour l'utilisateur `dev`.

## Variables d'environnement utiles

- `HOST_UID` / `HOST_GID` : si définis au `docker run`, l'entrypoint tentera d'ajuster l'UID/GID de l'utilisateur `dev` pour correspondre à l'hôte.
- `PUID` / `PGID` : build-args pour définir l'UID/GID par défaut de l'utilisateur `dev` lors de la construction de l'image.

Exemple d'exécution avec mapping d'UID/GID :

```bash
docker run --rm -it -e HOST_UID=$(id -u) -e HOST_GID=$(id -g) -v ${PWD}/config:/config k8s-cli-toolbox:latest
```

## Liste rapide des commandes disponibles dans l'image

- `kubectl`, `k9s`, `helm`, `argocd`, `kubectx`, `kubens`, `talosctl`, `omnictl`, `cilium`, `velero`, `hubble`, `talhelper`, `krew`.

## Personnalisation / mise à jour des versions

Pour mettre à jour la version d'un outil, passez l'argument `--build-arg` durant le `docker build`. Exemple :

```bash
docker build --build-arg HELM_VERSION=v3.15.4 -t k8s-cli-toolbox:helm-patched .
```

Si vous souhaitez ajouter un outil supplémentaire, éditez le `dockerfile` pour télécharger/installer le binaire dans `/usr/local/bin`.

## Dépannage

- Si des permissions sur `/config` posent problème, vérifiez les valeurs `HOST_UID`/`HOST_GID` et les droits sur le dossier hôte.
- Si un binaire ne se lance pas, vérifiez l'architecture et la variable d'ARG utilisée durant le build.
