---
title: "External Secrets bridge"
description: "Serve secrets of remote stores to Kubernetes through pasejo-bridge and External Secrets Operator."
weight: 3
aliases:
  - /self-hosting/external-secrets/
---

`pasejo-bridge` runs in a Kubernetes cluster as a machine device of one organization on a pasejo server and serves single secret values to the [Generic Webhook provider](https://external-secrets.io/latest/provider/webhook/) of external-secrets-operator (ESO). The bridge decrypts on its own, so the server never sees a value, and the server records every read under the tenant whose credential the request carried.

## Image

Each release publishes the bridge as a signed container image, `ghcr.io/metio/pasejo-bridge`, and as statically linked Linux binaries for x86_64 and aarch64 on the [releases page](https://github.com/metio/pasejo/releases). The image runs as uid 65532 without a shell and starts `pasejo-bridge serve`, which reads `/etc/pasejo-bridge/config.toml` unless `--config` or `PASEJO_BRIDGE_CONFIG` names another file. Verify it with cosign:

```sh
cosign verify ghcr.io/metio/pasejo-bridge:<version> \
  --certificate-identity-regexp '^https://github.com/metio/pasejo/.github/workflows/release.yml@' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

## Device keys and credentials

Create the bridge's device keys once and store them in a Secret:

```sh
pasejo-bridge keygen --output device.json
kubectl create secret generic pasejo-bridge-device --from-file=device.json
```

`keygen` writes a new file only, with mode `0600`, and refuses a path that exists. The keys are a [composite signing key](../organizations/composite-signatures.md) of ML-DSA-87 and ECDSA P-384, and a post-quantum age identity (ML-KEM-768 with X25519, recipient `age1pq1…`) that the organization's store keys are wrapped to. On stderr it prints the device's identifier, its age recipient and its fingerprint, which the approver compares later:

```text
Wrote device <identifier> to device.json.
Recipient: age1pq1…
Fingerprint: <fingerprint>
```

Create one credential per tenant, typically one per namespace:

```sh
pasejo-bridge credential --tenant team-a
```

The command prints a bearer token and a `[[credentials]]` block. The token goes into the tenant's namespace; the block goes into the bridge's configuration, which keeps only the token's SHA-256.

The tenant is what the audit trail records for each read: a credential is an audit label, not an access boundary. The bridge serves every store its device is granted to every credential it holds, and the store is whatever the request's URL names, so any tenant reads any of those stores by writing a SecretStore that names another one. Grant a bridge only stores that every one of its tenants may read. Teams that must not read each other's secrets need one bridge per team, each with its own device keys and machine identity and granted only that team's stores.

## Configuration

```toml
server = "https://pasejo.example"
org = "<organization identifier>"
genesis = "<genesis hash>"
device_file = "/etc/pasejo-bridge/device/device.json"
workload_token_file = "/var/run/secrets/pasejo/token"
label = "cluster-1"

[[credentials]]
tenant = "team-a"
token_sha256 = "..."
```

`org` and `genesis` are the `id` and `genesis` values that `pasejo org join` stored for the organization in the `[[servers.orgs]]` table of your pasejo configuration. The bridge checks the membership log against that genesis hash on every read.

The bridge signs in with a projected service-account token whose audience is `pasejo-server`. The server's `[[workload]]` configuration maps the service account to a machine name, for example `system:serviceaccount:pasejo:bridge` to `cluster-1`. Outside Kubernetes, or with a token that a program fetches on demand, the bridge can instead run `workload_token_command`; see [Machine sign-in](../self-hosting/machine-sign-in.md#pasejo-bridge) for both sources and the server's issuer configuration. Mount the token, the device Secret and the configuration into the bridge's pod and start it with `pasejo-bridge serve --config /etc/pasejo-bridge/config.toml`. It listens on port 8080 unless `listen` says otherwise.

Two more keys have defaults:

| Key | Default | Meaning |
|---|---|---|
| `label` | `pasejo-bridge` | The device label approvers see next to the fingerprint when the bridge enrolls. It is independent of the machine name the server's `[[workload]]` rules assign. |
| `timeout_seconds` | `10` | How long one request to the pasejo server may take in total before the bridge gives up on it. A read whose server request times out answers 503. |

## Approval and access

On its first start the bridge enrolls itself and answers every read with 503 until it is approved. An admin then admits it like [any device](../organizations/devices.md#fingerprints-and-approval) and grants it the stores it serves:

```sh
pasejo org role machine:cluster-1 member
pasejo org approve <device> --fingerprint "<fingerprint from keygen>"
pasejo store grant machine:cluster-1 reader --store prod
```

`/readyz` answers 200 once the device is active and 503 before; `/healthz` answers 200 while the process runs.

## Network access

The bridge listens on plain HTTP and has no TLS option, so the bearer token and every decrypted value cross the cluster network unencrypted. Keep port 8080 reachable only from the ESO controller, for example with a NetworkPolicy in the bridge's namespace. Adjust the labels to those of your bridge pods and of the namespace ESO runs in:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: pasejo-bridge
  namespace: pasejo
spec:
  podSelector:
    matchLabels:
      app.kubernetes.io/name: pasejo-bridge
  policyTypes:
    - Ingress
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              kubernetes.io/metadata.name: external-secrets
          podSelector:
            matchLabels:
              app.kubernetes.io/name: external-secrets
      ports:
        - protocol: TCP
          port: 8080
```

The policy takes effect only where the cluster's network plugin enforces NetworkPolicies. Without one, run the bridge only on a network that nobody untrusted can observe.

## Device files in another format

The bridge reads a device file's signing key only in the form `keygen` writes, `v1:mldsa87-p384:…`, and refuses to start with any other:

```text
the signing key is not a v1 mldsa87-p384 key; run `pasejo-bridge keygen` and enroll the new device
```

Create new keys with `pasejo-bridge keygen`, replace the Secret, revoke the old device with `pasejo org revoke` and approve the new one as in [Approval and access](#approval-and-access).

## SecretStore

Each namespace gets its own SecretStore and credential, which gives every read the namespace's tenant label. The label does not keep the namespace to the store its SecretStore names; see [Device keys and credentials](#device-keys-and-credentials).

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: pasejo-bridge-credential
  namespace: team-a
  labels:
    external-secrets.io/type: webhook
stringData:
  token: "<token printed by pasejo-bridge credential>"
---
apiVersion: external-secrets.io/v1
kind: SecretStore
metadata:
  name: pasejo
  namespace: team-a
spec:
  provider:
    webhook:
      url: "http://pasejo-bridge.pasejo.svc:8080/v1/secrets/prod/{{ .remoteRef.key }}"
      result:
        jsonPath: "$.value"
      headers:
        Authorization: "Bearer {{ .auth.token }}"
      secrets:
        - name: auth
          secretRef:
            name: pasejo-bridge-credential
---
apiVersion: external-secrets.io/v1
kind: ExternalSecret
metadata:
  name: database
  namespace: team-a
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: pasejo
    kind: SecretStore
  target:
    name: database
  data:
    - secretKey: password
      remoteRef:
        key: db/production
```

The path names the store by its label or identifier, followed by the secret's name, which may contain `/`. The reply is `{"value": "..."}` with the whole secret. The query parameter `line=N` selects one line (negative numbers count from the end) and `field=KEY` the value of a `KEY: value` field, as `pasejo secret show --line` and `--field` do. ESO passes no property to the template, so a field has to travel in the key itself, for example `key: "db/production?field=username"`; this relies on ESO inserting the key into the URL unescaped, which has not been verified for every ESO version.

## Status codes

| Status | Meaning | ESO's reaction |
|---|---|---|
| 200 | the value | writes it to the target Secret |
| 400 | malformed query parameters | error, retried |
| 401 | missing or unknown credential | error, retried |
| 404 | the name is absent from the store's verified index | runs the ExternalSecret's `deletionPolicy` |
| 422 | the secret has no such line or field | error, retried |
| 503 | the server, the approval, the store, its keys or its index are unavailable | error, retried |

The bridge answers 404 only for a name it looked up in an index it fetched and verified. An unknown store, a revoked grant or a server outage answers 503, so none of them deletes Secrets in the cluster.

## Limits

The bridge holds a plaintext value only while it answers one request. Once ESO has written the value to a Kubernetes Secret, Kubernetes' own controls protect it. The audit trail names the tenant label of the credential, not the ExternalSecret, because ESO does not tell the webhook which ExternalSecret asked. A tenant label records who read; it refuses nothing, and every credential reads every store granted to the bridge.
