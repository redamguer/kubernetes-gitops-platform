#!/bin/sh
set -eu

################################################################################
# Script: detect_talos_changes.sh
# But: détecter si des changements pertinents (versions ou patches) ont eu lieu
#       dans les dossiers `*-talos-*` du repo. Conçu pour être utilisé dans CI
#       afin de générer des variables indiquant si Talos/K8s/patches ont changé.
################################################################################

############################################
# Determine BASE SHA (merge request target or previous commit)
############################################
# On tente plusieurs variables CI pour retrouver le SHA de base comparé.
if [ -n "${CI_MERGE_REQUEST_TARGET_BRANCH_SHA:-}" ] && \
   git cat-file -e "$CI_MERGE_REQUEST_TARGET_BRANCH_SHA^{commit}" 2>/dev/null; then
    BASE_SHA="$CI_MERGE_REQUEST_TARGET_BRANCH_SHA"
elif [ -n "${CI_COMMIT_BEFORE_SHA:-}" ] && \
     git cat-file -e "$CI_COMMIT_BEFORE_SHA^{commit}" 2>/dev/null; then
    BASE_SHA="$CI_COMMIT_BEFORE_SHA"
else
    BASE_SHA=""  # Pas de base disponible (ex: pipeline sur branche sans historique)
fi

echo "### Using BASE_SHA=${BASE_SHA:-NONE}" >&2


############################################
## Detect clusters (répertoires locales matching pattern)
############################################
# On recherche des dossiers en racine qui contiennent "-talos-" (ex: dc1-talos-01)
CLUSTERS=$(find . -maxdepth 1 -type d -name "*-talos-*")


############################################
## Boucle sur chaque cluster détecté
############################################
for cluster in $CLUSTERS; do

    CLUSTER_PATH="$cluster/talos/talconfig.yaml"  # chemin attendu vers talconfig

    if [ ! -f "$CLUSTER_PATH" ]; then
        echo "# Skipping $cluster : no talconfig.yaml" >&2
        continue
    fi

    # Normalise la clé pour usage dans noms de fichiers / variables (ex: dc1_talos_01 -> CLUSTER_DC1_TALOS_01)
    CLKEY=$(echo "${cluster#./}" | tr '/-' '_' | tr '[:lower:]' '[:upper:]')
    OLD="/tmp/old_${CLKEY}.yaml"

    ############################################
    # Retrieve OLD YAML from BASE_SHA, else fallback {}
    ############################################
    if [ -n "$BASE_SHA" ] && \
       git show "$BASE_SHA:$CLUSTER_PATH" > "$OLD" 2>/dev/null; then
        true
    else
        echo "{}" > "$OLD"
    fi

    # Sanitize: si le YAML récupéré est invalide, on remplace par objet vide
    if ! yq e '.' "$OLD" >/dev/null 2>&1; then
        echo "{}" > "$OLD"
    fi

    # Si le fichier actuel est invalide, on skippe
    if ! yq e '.' "$CLUSTER_PATH" >/dev/null 2>&1; then
        continue
    fi


    ############################################
    # Extract versions (talosVersion & kubernetesVersion)
    ############################################
    OLD_TALOS=$(yq e '.talosVersion // ""' "$OLD")
    NEW_TALOS=$(yq e '.talosVersion // ""' "$CLUSTER_PATH")

    OLD_K8S=$(yq e '.kubernetesVersion // ""' "$OLD")
    NEW_K8S=$(yq e '.kubernetesVersion // ""' "$CLUSTER_PATH")

    [ "$OLD_TALOS" != "$NEW_TALOS" ] && TALOS_CHANGED=true || TALOS_CHANGED=false
    [ "$OLD_K8S" != "$NEW_K8S" ] && K8S_CHANGED=true || K8S_CHANGED=false


    ############################################
    # Extract patch sections SAFELY (root / controlPlane / worker)
    # On exporte en fichiers temporaires pour calculer un hash et détecter changements
    ############################################
    yq e '.patches // []' "$OLD" > /tmp/old_root_"$CLKEY".yaml
    yq e '.controlPlane.patches // []' "$OLD" > /tmp/old_cp_"$CLKEY".yaml
    yq e '.worker.patches // []' "$OLD" > /tmp/old_worker_"$CLKEY".yaml

    yq e '.patches // []' "$CLUSTER_PATH" > /tmp/new_root_"$CLKEY".yaml
    yq e '.controlPlane.patches // []' "$CLUSTER_PATH" > /tmp/new_cp_"$CLKEY".yaml
    yq e '.worker.patches // []' "$CLUSTER_PATH" > /tmp/new_worker_"$CLKEY".yaml

    # Hashes pour détecter toute différence dans les patches (root/cp/worker)
    OLD_HASH=$(sha256sum /tmp/old_root_"$CLKEY".yaml /tmp/old_cp_"$CLKEY".yaml /tmp/old_worker_"$CLKEY".yaml | sha256sum | cut -d ' ' -f1)
    NEW_HASH=$(sha256sum /tmp/new_root_"$CLKEY".yaml /tmp/new_cp_"$CLKEY".yaml /tmp/new_worker_"$CLKEY".yaml | sha256sum | cut -d ' ' -f1)

    ############################################
    # detect patch file changes (détection basée sur git diff pour les fichiers patchs)
    ############################################
    if [ -n "$BASE_SHA" ] && \
       git diff --name-only "$BASE_SHA"..."$CI_COMMIT_SHA" |
       grep -q "^${cluster}/talos/talhelper/patches/"; then
        PATCH_FILES_CHANGED=true
    else
        PATCH_FILES_CHANGED=false
    fi

    ############################################
    # Final - calcule si les patches ou versions ont changé
    ############################################
    PATCH_CHANGED=false
    [ "$OLD_HASH" != "$NEW_HASH" ] && PATCH_CHANGED=true
    [ "$PATCH_FILES_CHANGED" = "true" ] && PATCH_CHANGED=true

    PREFIXED_KEY="CLUSTER_${CLKEY}"
    # Output variables that can be capturées par la CI
    echo "${PREFIXED_KEY}_PATCHES_CHANGED=$PATCH_CHANGED"
    echo "${PREFIXED_KEY}_TALOS_VERSION_CHANGED=$TALOS_CHANGED"
    echo "${PREFIXED_KEY}_KUBERNETES_VERSION_CHANGED=$K8S_CHANGED"

done
