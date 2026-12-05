---
title: "Kubernetes with kurly"
description: "Deploy pasejo-server and pasejo-bridge on Kubernetes with the kurly workloads."
weight: 3
---

[kurly](https://github.com/metio/kurly) carries two Jsonnet workloads for pasejo:
`workloads/pasejo/server.libsonnet` for [pasejo-server](server.md) and
`workloads/pasejo/bridge.libsonnet` for the
[External Secrets bridge](../integrations/external-secrets.md). Both run the signed upstream
images (`ghcr.io/metio/pasejo-server` and `ghcr.io/metio/pasejo-bridge`, pinned by
tag and digest) as uid 65532 with a read-only
root filesystem. kurly writes no Secret for either; you create the Secrets they
read. The kurly README describes how to import its library and render a
workload.

> [!WARNING] Test coverage
> kurly's smoke test boots the server on a kind cluster against a throwaway
> PostgreSQL with `dbSslMode='disable'`, and applies the bridge's manifests as a
> server-side dry run. These have not been tested: sign-in through an OpenID
> Connect provider, the default `dbSslMode='require'` against a real
> CloudNativePG cluster, a bridge approved and serving External Secrets Operator
> end to end, and more than one bridge replica.

## Server

The server keeps its data in PostgreSQL. Its defaults pair with a CloudNativePG
cluster named `pasejo-db` from kurly's `cnpg-cluster` workload: the rendered
`config.toml` names the host, port, database and `sslmode`, and the server reads
the user and password from the `username` and `password` keys of the
`pasejo-db-app` Secret CloudNativePG creates. It applies its migrations on start
and runs as a rolling Deployment of
[two replicas](operations.md#several-replicas).

```jsonnet {title="main.jsonnet"}
local kurly = import 'github.com/metio/kurly/main.libsonnet';
local cnpg = import 'github.com/metio/kurly/workloads/cnpg-cluster/cluster.libsonnet';
local server = import 'github.com/metio/kurly/workloads/pasejo/server.libsonnet';
kurly.list([
  cnpg(name='pasejo-db', database='pasejo', owner='pasejo'),
  server(
    publicUrl='https://pasejo.example.com',
    oidc={ issuer: 'https://id.example.com', clientId: 'pasejo' },
    settings={ trusted_proxies: ['10.0.0.0/8'] },
  )
  + kurly.expose.gateway('pasejo.example.com', 'shared-gateway'),
])
```

The Secret named by `secretName` holds `master-key` and, when `oidc` is set,
`oidc-client-secret`. Create the master key once and keep a copy offline: a server
started with a different one signs with a checkpoint key every client refuses.

```shell
podman run --rm ghcr.io/metio/pasejo-server:<version> keygen > master-key
kubectl create secret generic pasejo-server --from-file=master-key --from-literal=oidc-client-secret=<secret>
```

Register `<publicUrl>/auth/callback` as the redirect URI at the identity provider.
Behind a gateway, list its networks in `trusted_proxies`, so audit events, sign-in
rate limits and the break-glass networks see the client's address; see
[Limits](operations.md#limits).

| Parameter | Default | Meaning |
|---|---|---|
| `name` | `pasejo-server` | Name of the Deployment and its Service |
| `image` | the pinned upstream image | Server image |
| `replicas` | `2` | Number of replicas |
| `publicUrl` | none | URL clients and browsers reach the server at; the server refuses to start without it |
| `dbHost`, `dbPort`, `dbName` | `pasejo-db-rw`, `5432`, `pasejo` | PostgreSQL connection |
| `dbSecret` | `pasejo-db-app` | Secret with the database `username` and `password` |
| `dbSslMode` | `require` | libpq `sslmode`; `require` encrypts without checking the certificate |
| `secretName` | `pasejo-server` | Secret with `master-key` and `oidc-client-secret` |
| `oidc` | none | `{ issuer, clientId, scopes? }` of the identity provider; without it only workload identities and the break-glass account sign in |
| `settings` | `{}` | Further tables of `config.toml`: `workload`, `break_glass`, `audit`, `orgs`, `trusted_proxies`, `limits`, `apps` |
| `files` | `{}` | Further files in `/etc/pasejo-server`, such as the JWKS a `[[workload]]` issuer reads through `jwks_file` |
| `metricsPort` | none | Port that serves [`/metrics`](operations.md#metrics) apart from the main listener |
| `logLevel` | `warn` | `RUST_LOG` filter |
| `resources` | 50m CPU and 64Mi requested, 256Mi memory limit | Container resources |

`verify-full` as `dbSslMode` also checks the database's certificate and needs the
CA in `sslrootcert`, which you pass through `settings.database_url`. The
administrative commands run in the same image; [Operations](operations.md#break-glass-account)
describes the break-glass account:

```shell
kubectl exec deploy/pasejo-server -- pasejo-server break-glass create
```

## Bridge

The bridge runs as a machine device of one organization. Create its device keys
and one credential per tenant with the `pasejo-bridge` binary, as described in
[External Secrets bridge](../integrations/external-secrets.md), then deploy it beside External
Secrets Operator:

```jsonnet {title="main.jsonnet"}
local kurly = import 'github.com/metio/kurly/main.libsonnet';
local bridge = import 'github.com/metio/kurly/workloads/pasejo/bridge.libsonnet';
kurly.list(
  bridge(
    server='https://pasejo.example.com',
    org='<organization identifier>',
    genesis='<genesis hash>',
    label='cluster-1',
    credentials=[{ tenant: 'team-a', token_sha256: '<token_sha256 printed by pasejo-bridge credential>' }],
  )
  + kurly.network.kubernetes(allowFrom=[{ namespace: 'external-secrets', ports: [8080] }])
)
```

The bridge serves plain HTTP inside the cluster, so the example admits the
`external-secrets` namespace and nothing else. Its configuration keeps only the
SHA-256 of each bearer token and is a ConfigMap; the device keys come from the
Secret named by `deviceSecret`.

The bridge signs in with a token for its own ServiceAccount, issued for the
audience `pasejo-server` and rotated by the kubelet. The server maps that token to
a machine name through a workload issuer whose `issuer` is the cluster's
service-account issuer, with the cluster's JWKS (`kubectl get --raw /openid/v1/jwks`)
passed to the server through `files` (see [Machine sign-in](machine-sign-in.md) for
the issuer's fields):

```jsonnet
settings={
  workload: [{
    issuer: 'https://kubernetes.default.svc.cluster.local',
    jwks_file: '/etc/pasejo-server/jwks.json',
    rules: [{ subject: 'system:serviceaccount:pasejo:pasejo-bridge', machine: 'cluster-1' }],
  }],
},
```

Until an admin approves the device, every read answers 503 and `/readyz` keeps the
pod out of the Service. Approve it and grant it stores with the commands in
[External Secrets bridge](../integrations/external-secrets.md#approval-and-access).

| Parameter | Default | Meaning |
|---|---|---|
| `name` | `pasejo-bridge` | Name of the Deployment, its Service and its ServiceAccount |
| `image` | the pinned upstream image | Bridge image |
| `replicas` | `1` | Number of replicas; every replica signs in as the same device |
| `server` | none | Base URL of the pasejo server |
| `org`, `genesis` | none | The organization's `id` and `genesis` hash as `pasejo org join` stored them |
| `label` | the bridge's default | Device label approvers see |
| `credentials` | `[]` | `[{ tenant, token_sha256 }]`, one per tenant; the bridge refuses to start without one |
| `deviceSecret` | `pasejo-bridge-device` | Secret with `device.json` |
| `audience` | `pasejo-server` | Audience of the ServiceAccount token, which the server's workload issuer must expect |
| `settings` | `{}` | Further keys of `config.toml`, such as `timeout_seconds` |
| `logLevel` | `warn` | `RUST_LOG` filter |
| `resources` | 20m CPU and 32Mi requested, 128Mi memory limit | Container resources |
