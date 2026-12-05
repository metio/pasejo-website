---
title: "pasejo-server"
description: "Run the server that holds remote stores for teams, from its signed image or release binaries."
weight: 1
---

`pasejo-server` holds remote stores for teams: it keeps encrypted objects, an encrypted index and the signed membership log of each organization, signs people in through your identity provider and records every access in a tamper-evident [audit trail](audit.md). It never sees a secret, a secret name or a store name. The server is licensed AGPL-3.0-or-later.

Each release publishes the server as a signed container image, `ghcr.io/metio/pasejo-server`, and as statically linked Linux binaries for x86_64 and aarch64 on the [releases page](https://github.com/metio/pasejo/releases). The image runs as uid 65532 without a shell, reads its configuration from `/etc/pasejo-server/config.toml` and starts `pasejo-server serve`.

## Verify the image

Images are signed with cosign keyless by the release workflow:

```sh
cosign verify ghcr.io/metio/pasejo-server:<version> \
  --certificate-identity-regexp '^https://github.com/metio/pasejo/.github/workflows/release.yml@' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

The release binaries are covered by the signed `SHA256SUMS` file of the release.

## Master key

The master key derives the server's checkpoint signing key and the key that encrypts the break-glass account's TOTP secret. Create it once and keep a copy offline: a server with a different master key signs with a different checkpoint key, which every client refuses, and cannot verify the break-glass account's codes.

```sh
podman run --rm ghcr.io/metio/pasejo-server:<version> keygen | podman secret create pasejo-master-key -
```

## Configuration

A minimal configuration with SQLite:

```toml
public_url = "https://pasejo.example.com"
database_url = "sqlite:///var/lib/pasejo-server/pasejo.db?mode=rwc"
master_key_file = "/etc/pasejo-server/master.key"

[oidc]
issuer = "https://id.example.com"
client_id = "pasejo"
client_secret_file = "/etc/pasejo-server/oidc-secret"
```

PostgreSQL works the same way with `database_url = "postgres://db.example.com/pasejo"`. Leave the user and password out of the URL and pass them in the environment as `PGUSER` and `PGPASSWORD`, which the [kurly workload](kubernetes.md) does, so no credential lands in the configuration file. The server applies its migrations on start; `pasejo-server migrate` applies them without serving.

Register `<public_url>/auth/callback` as the redirect URI at your identity provider. The server listens on `0.0.0.0:8080` unless `listen` says otherwise, and terminates TLS itself when `[tls]` names a `certificate` and a `key`; behind a reverse proxy, list the proxy's networks in `trusted_proxies` so the server takes the client's address from the forwarded headers for audit events, sign-in rate limits and the break-glass networks; see [Limits](operations.md#limits).

The other tables are optional:

| Table | Purpose |
|---|---|
| `[[workload]]` | Workload token issuers, such as a Kubernetes cluster or GitHub Actions, with rules mapping subjects to machine users; see [Machine sign-in](machine-sign-in.md) |
| `[break_glass]` | `enabled` and the `networks` the [break-glass account](operations.md#break-glass-account) may sign in from (loopback by default) |
| `[audit]` | [Checkpoint cadence](audit.md#checkpoints), [`retention_days`](audit.md#retention), a [copy of every event on stdout](audit.md#export-to-stdout), and a [signed webhook](audit.md#webhook) |
| `[orgs]` | [Who may create organizations](../organizations/members.md#organization-creation): `anyone`, `nobody` or the `listed` `creators` |
| `[plans]` | [Plan limits](plans.md#plan-catalog) for seats, devices, stores and storage, the plan new organizations get, and what happens to [lapsed organizations](plans.md#subscription-status) |
| `[billing]` | [Paddle Billing](plans.md#paddle-billing) notifications that set organizations' plans from their subscriptions |
| `[limits]` | [Sign-in attempts per minute and request body sizes](operations.md#limits) |
| `[passkeys]` | [Passkey sign-in and sign-up](#passkeys) on the server's own pages, and who may create an account |
| `[apps]` | `redirect_uris` the Android and iOS apps may return to after signing in (`wtf.metio.pasejo:/auth` by default) |
| `[policy]` | [Organization policies](../organizations/policies.md) every organization on this server is held to, such as `key_protection = "verified"` or `device_approval = "manual"` |
| `metrics_listen` | A separate address serving [Prometheus metrics](operations.md#metrics); the main listener never serves them |

The `[policy]` table takes the keys of `pasejo org policy set` plus `offline_reads` and `device_approval`. The server refuses to start with a key or value it does not know, publishes the table in `GET /v1/server` so clients merge it into every organization's policy, and refuses organization changes that would set a looser value. It enforces `key_protection` when devices enroll and `min_client_version` on every request from a pasejo client. [Policy layers](../organizations/policies.md#policy-layers) describes how the table combines with the organization's own policies and a computer's policy file.

### Passkeys

The `[passkeys]` table lets people sign in with passkeys on the server's own pages and, when `registration` allows it, create accounts with them. Passkey accounts carry a display name and no email address; [Accounts and passkeys](../organizations/accounts.md) describes sign-up, recovery codes and the account page from the user's side.

```toml
[passkeys]
enabled = true
registration = "invited"
```

| Key | Default | Meaning |
|---|---|---|
| `enabled` | `false` | Serves the passkey pages and their endpoints. Every browser sign-in, from `pasejo server login`, the apps and the browser console, then starts on the passkey page, which also links to the identity provider when `[oidc]` is configured. |
| `rp_id` | the host of `public_url` | The relying party identifier passkeys are scoped to. It must be a domain. |
| `origins` | the origin of `public_url` | The origins whose pages may run passkey ceremonies. Each must be a bare origin (scheme, host and port, no path) whose host is `rp_id` or a subdomain of it. |
| `app_origins` | empty | Origins of native apps that run passkey ceremonies as their own WebAuthn clients, in the form `android:apk-key-hash:<hash>`, where the hash is the unpadded base64url SHA-256 of the app's signing certificate. With the list empty, apps sign in through the browser. |
| `registration` | `nobody` | Who may create an account: `anyone`, `invited` (people holding an open [invitation](../organizations/members.md#invitations)) or `nobody`, which signs in existing accounts only. |

The server refuses to start when `rp_id` is no domain, an origin is no bare origin on `rp_id`, or an entry of `app_origins` is not an app origin. A sign-up that redeems an invitation is admitted under `invited` and `anyone`, and refused when the invitation is used, revoked or expired or the organization's [plan](plans.md) admits no further member.

## Run the container

The server runs as uid 65532, so the key files it reads must be readable by that uid. Podman secrets mounted with that owner keep them unreadable to everyone else:

```sh
podman secret create pasejo-oidc-secret oidc-secret
podman volume create pasejo-server
podman run --detach --name pasejo-server \
  --publish 8080:8080 \
  --volume pasejo-server:/var/lib/pasejo-server \
  --volume ./config.toml:/etc/pasejo-server/config.toml:ro,Z \
  --secret pasejo-master-key,target=/etc/pasejo-server/master.key,uid=65532,mode=0400 \
  --secret pasejo-oidc-secret,target=/etc/pasejo-server/oidc-secret,uid=65532,mode=0400 \
  ghcr.io/metio/pasejo-server:<version>
```

`/healthz` answers 200 while the process runs and `/readyz` answers 200 while the database is reachable, which suits liveness and readiness probes.

The administrative commands run in the same image against the same configuration:

```sh
podman exec pasejo-server pasejo-server break-glass create
podman exec pasejo-server pasejo-server audit prune --days 400
```

`break-glass create` prints the account's password and TOTP secret once. The account is independent of your identity provider and signs in on `<public_url>/console/break-glass.html` from the networks `[break_glass]` allows. [Operations](operations.md) describes what the account can do, the emergency sign-in window and running several replicas.

## Next steps

Register a device with `pasejo server login <public_url>` and create an organization with `pasejo org create`; see [pasejo server](../commands/pasejo-cmd-server.md) and [pasejo org](../commands/pasejo-cmd-org.md). The [browser console](../clients/console.md) is served at `<public_url>/console/`. To sign in CI jobs and other machines without a person, see [Machine sign-in](machine-sign-in.md). [Members and roles](../organizations/members.md) describes who may do what in an organization, and [Devices](../organizations/devices.md) how devices are approved. To serve secrets to Kubernetes, see [External Secrets bridge](external-secrets.md).
