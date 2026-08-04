# Security

This repository is provided as a sanitized **reference / showcase** of a Kubernetes GitOps
platform. It contains no live credentials, real IP ranges, or working SOPS-encrypted secrets.

## How secrets are handled here

- **SOPS / age** — encrypted at rest; the decryption key is provided via environment/CI variable
  and never committed. Secret files (e.g. `talsecret.sops.yaml`) are git-ignored.
- **External Secrets Operator** — fetches secrets from Vault at runtime; no secret material in Git.
- **Sealed Secrets** — static secrets are sealed by a cluster key so manifests are safe in Git.

## If you fork or reuse this

Replace every placeholder before use:

- `git@github.com:<YOUR>/kubernetes-gitops-platform.git` — your own repository.
- `.sops.yaml` — `age1<YOUR_AGE_PUBLIC_KEY>` with your own generated age key
  (`age-keygen -o age.key`).
- `<YOUR_GITLAB_PAT>`, `<CHANGE_ME>`, `<GROUP>/<PROJECT>` — your own values.
- The `192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24` documentation IP ranges.

## Reporting a vulnerability

Please open a private issue if this project is built upon in production.