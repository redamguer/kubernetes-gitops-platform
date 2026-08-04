# Kubernetes GitOps Platform

A production-grade, multi-data-center Kubernetes platform built entirely as code with
[GitOps](https://www.weave.works/technologies/gitops/). Talos Linux clusters are provisioned
and upgraded with `talhelper`, everything is deployed via [ArgoCD](https://argo-cd.readthedocs.io/)
using an _app-of-apps_ pattern, and secrets are handled with
[SOPS](https://github.com/getsoff/sops)/age, [External Secrets Operator](https://external-secrets.io/)
backed by Vault, and Sealed Secrets. GitLab CI automates cluster config generation, apply, and upgrades.

> **Note:** This is a sanitized representation of an internal internship project. Company
> identifiers, internal hostnames, real IP ranges, and live secrets have been removed. IP
> addresses are replaced with [RFC 5737](https://datatracker.ietf.org/doc/html/rfc5737)
> documentation ranges (e.g. `192.0.2.x`, `198.51.100.x`), and SOPS-encrypted secrets are **not**
> published. Replace the placeholders with your own values before use.

---

## Highlights

- **2 Kubernetes clusters** (DC1, DC2) on Talos Linux — immutable, Kubernetes-native OS.
- **100% GitOps** — ArgoCD bootstrap via `bootstrap/root-app`, infra & workloads defined in Git.
- **Hybrid networking** — [MetalLB](https://metallb.universe.tf/) (L2 + BGP with 2 peers and BFD)
  + [Traefik](https://traefik.io/) ingress using the Gateway API.
- **mTLS / PKI** — cert-manager + Let's Encrypt for wildcard certificates.
- **DNS automation** — external-dns synchronizes DNS records (Gandi HTTP API + RFC2136).
- **Secrets management** — SOPS/age, External Secrets Operator → Vault, Sealed Secrets.
- **Observability** — Prometheus + Grafana, OpenSearch / ELK (fluent-bit, Logstash, Kibana).
- **Security** — CrowdSec (attack/IPS), Falco (runtime security), Open Policy Agent (admission).
- **Storage & backup** — Rook-Ceph, Velero (+ MinIO), Velero-UI.
- **Automation** — Renovate bot, GitLab CI for cluster config generation / apply / upgrade.

## Technology stack

| Area               | Tools                                                              |
|--------------------|-------------------------------------------------------------------|
| Platform OS        | Talos Linux                                                        |
| Kubernetes         | Kubernetes (v1.3x)                                                 |
| GitOps             | ArgoCD (app-of-apps), ApplicationSet                              |
| Provisioning       | talhelper / talosctl                                               |
| Networking         | MetalLB (BGP), Traefik, Gateway API, Cilium (CNI)                  |
| Ingress / mTLS     | Traefik, cert-manager, Let's Encrypt, external-dns                 |
| Secrets            | SOPS/age, External Secrets Operator, HashiCorp Vault, SealedSecrets|
| Monitoring & logs  | Prometheus, Grafana, OpenSearch, ELK (fluent-bit, Logstash, Kibana)|
| Security           | CrowdSec, Falco, Open Policy Agent                                 |
| Storage / backup   | Rook-Ceph, Velero, MinIO                                           |
| CI/CD              | GitLab CI                                                          |

## Repository layout

```
.
├── bootstrap/               # ArgoCD bootstrap ("root app" + per-app Applications)
│   └── root-app/
├── dc1-talos-01/            # Cluster DC1
│   ├── talos/               # talhelper config + node patches
│   └── platform-infra/      # Infrastructure-as-code (one dir per component)
├── dc2-talos-01/            # Cluster DC2
│   └── platform-infra/
├── docs/                    # Architecture & schema diagrams (drawio)
├── tools/                   # Helper scripts & tooling
│   ├── detect_talos_changes.sh
│   ├── redact_ips.py
│   └── govc/vmware.sh
├── .sops.yaml               # SOPS/age encryption rules (placeholder key)
└── gitlab-ci.yaml           # GitLab CI pipelines
```

Each component under `platform-infra/` typically contains a `Chart.yaml`, `values.yaml`, and a
`resources/` folder with raw manifests (IngressRoutes, ClusterSecretStores, HTTPRoutes, etc.),
deployed through ArgoCD.

## Getting started

### Prerequisites

- [talhelper](https://github.com/budimanjojo/talhelper)
- [talosctl](https://www.talos.dev/v1.10/introduction/getting-started/)
- [sops](https://github.com/getsoff/sops) + [age](https://age-encryption.org/) (to encrypt/decrypt secrets)
- A Talos/Kubernetes cluster to target (or a lab environment)

### Download Talos configs for a cluster

```bash
cd dc1-talos-01/talos
# Decrypt your own SOPS-encrypted secrets first (see Security section)
sops -d talsecret.sops.yaml > talsecret.yaml

# Validate and generate machine configs
talhelper validate
talhelper genconfig

# Generate apply commands (GitLab CI does this automatically on change)
talhelper gencommand apply > apply.sh
```

### Bootstrap ArgoCD

Point the `root-app` at this repository (the Application manifests in `bootstrap/root-app/*.yaml`
already target `git@github.com:redamguer/kubernetes-gitops-platform.git`) and let ArgoCD sync the
ApplicationSet for each cluster.

### CI/CD

`gitlab-ci.yaml` defines three jobs for each cluster (auto-detected via `dc*-talos-*`):

- **detect_talos_changes** — detect which clusters/patches changed.
- **update_talos_patch / update_talos_version / update_K8S_version** — decrypt secrets, validate &
  generate configs with talhelper, then apply / upgrade nodes.

> The pipeline expects `SOPS_AGE_KEY` configured in the GitLab CI/CD variables to decrypt
> SOPS-encrypted files.

## Security & secrets handling

- **SOPS / age**: cluster bootstrap secrets are encrypted with SOPS. The key is provided as an
  environment variable and never committed. `talsecret.sops.yaml` is intentionally **excluded**
  from this public repository.
- **External Secrets Operator → Vault**: application secrets are fetched from Vault at runtime and
  never stored in Git.
- **Sealed Secrets**: some static secrets are sealed (encrypted by a controller key that never
  leaves the cluster) so the manifests are safe to store in Git.

Note: because real IPs and secrets have been removed/anonymized, this repository is intended as a
**reference and showcase** rather than a drop-in production configuration.

## Status

Internship project — maintained for learning and portfolio purposes. Not accepting external
contributions.

## License

Distributed under the [MIT License](LICENSE).