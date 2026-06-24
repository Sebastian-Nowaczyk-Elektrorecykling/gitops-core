# Talos Argo CD Platform GitOps Repository

This repository is an app-of-apps bootstrap for a Talos Kubernetes cluster that already has a basic Argo CD installation.

It installs and wires together:

- Rook/Ceph in `rook-ceph`, using Talos node storage exposed as `r-rookdata` raw volumes.
- Ceph-CSI driver resources through the `ceph-csi-drivers` chart.
- Ceph storage services:
  - `ceph-block` RBD StorageClass, marked default.
  - `ceph-filesystem` CephFS StorageClass.
  - `ceph-bucket` ObjectBucketClaim StorageClass.
- CloudNativePG operator in `cnpg-system`.
- CloudNativePG clusters for:
  - Keycloak database in `keycloak`.
  - Gitea database in `gitops-gitea`.
- Keycloak in `keycloak`, configured as the SSO issuer for Argo CD and Gitea.
- Argo CD OIDC configuration against Keycloak.
- A dedicated Gitea instance in `gitops-gitea`, backed by Ceph storage and CloudNativePG.

The repo intentionally keeps Gitea in `gitops-gitea` so a separate Gitea instance can be added later without namespace or release-name conflicts.

## Repository layout

```text
bootstrap/root-app.yaml                 # Apply this once to existing Argo CD
clusters/talos/                         # App-of-apps child Applications
platform/namespaces/                    # Namespaces and Argo CD repo credentials
platform/rook-ceph/cluster/             # CephCluster, pools, storage classes
platform/postgres/keycloak/             # Keycloak CloudNativePG Cluster
platform/postgres/gitea/                # Gitea CloudNativePG Cluster
platform/keycloak/prereqs/              # Keycloak bootstrap secrets
platform/argocd-sso/                    # Argo CD OIDC ConfigMaps/Secret key
platform/gitops-gitea/prereqs/          # Gitea admin and OAuth secrets
hack/set-repo-url.sh                    # Replace repo URL placeholders
hack/generate-secret-values.sh          # Print replacement secret values
docs/operations.md                      # Day-2 checks and notes
```

## Before you commit

### 1. Replace the repository URL

Every Argo CD `Application` uses this placeholder:

```text
REPLACE_WITH_YOUR_GIT_REPO_URL
```

Run:

```sh
./hack/set-repo-url.sh https://git.example.com/platform/talos-argocd-platform.git
```

### 2. Replace hostnames

Replace these placeholders throughout the repo:

```text
argocd.example.com
sso.example.com
git.example.com
```

They appear in OIDC redirect URLs, Keycloak ingress values, Gitea ingress values, and Argo CD's external URL.

### 3. Replace committed placeholder secrets

Run:

```sh
./hack/generate-secret-values.sh
```

Then replace every `CHANGE_ME_...` value:

```sh
grep -R "CHANGE_ME" -n .
```

The same client secret value must be used in both places for each OIDC client:

- `CHANGE_ME_ARGOCD_OIDC_CLIENT_SECRET` in Keycloak and Argo CD.
- `CHANGE_ME_GITEA_OIDC_CLIENT_SECRET` in Keycloak and Gitea.

### 4. Verify the Talos storage shape

This repo assumes each eligible node has a raw block partition/device discoverable by Rook through one of these paths:

```text
/dev/disk/by-partlabel/u-r-rookdata
/dev/disk/by-label/u-r-rookdata
/dev/disk/by-id/*r-rookdata*
```

That selection is in:

```text
platform/rook-ceph/cluster/ceph-cluster.yaml
```

Important: Rook OSDs need raw devices or raw partitions. If your Talos `r-rookdata` volume is formatted and mounted as a filesystem under `/var/mnt/r-rookdata`, do not point Rook at the mounted directory. Adjust your Talos storage configuration so Rook can consume a raw disk or raw partition, or edit `devicePathFilter` to match the actual raw device path.

### 5. Tune replicas for small clusters

Defaults are set for a three-node or larger cluster:

- Ceph MON count: `3`
- Ceph replicated pool size: `3`
- CloudNativePG instances: `3`

For a one-node or two-node lab, edit:

```text
platform/rook-ceph/cluster/ceph-cluster.yaml
platform/rook-ceph/cluster/ceph-blockpool.yaml
platform/rook-ceph/cluster/ceph-filesystem.yaml
platform/rook-ceph/cluster/ceph-objectstore.yaml
platform/postgres/keycloak/cluster.yaml
platform/postgres/gitea/cluster.yaml
```

## Bootstrap

Commit and push the repository, then apply the root app to your existing Argo CD:

```sh
kubectl apply -f bootstrap/root-app.yaml
```

Or create the root app from the Argo CD UI/API using the same file.

The first convergence can require several automated sync passes because CRDs, storage classes, Ceph health, and CNPG clusters become available asynchronously.

## Login flow after convergence

- Keycloak admin console: `https://sso.example.com/`
- Argo CD: `https://argocd.example.com/`
- Gitea: `https://git.example.com/`

The Argo CD local `admin` account is not disabled by this repo. Keep it enabled until Keycloak login is confirmed.

## What is deliberately not included

- An ingress controller.
- cert-manager or TLS certificate automation.
- External DNS.
- Backup targets for CloudNativePG or Ceph.
- Vault, External Secrets Operator, Sealed Secrets, or SOPS.

Those are good follow-up layers after the storage, database, SSO, and Git service foundation is stable.
