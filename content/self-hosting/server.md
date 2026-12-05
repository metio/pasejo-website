---
title: "pasejo-server"
description: "Run the server that holds remote stores for teams, from its signed image or release binaries."
weight: 1
---

`pasejo-server` holds remote stores for teams: it keeps encrypted objects, an encrypted index and the signed membership log of each organization, signs people in through your identity provider and records every access in a tamper-evident [audit trail](audit.md). It never sees a secret, a secret name or a store name. The server is licensed AGPL-3.0-or-later.

Each release publishes the server as a signed container image, `ghcr.io/metio/pasejo-server`, and as statically linked Linux binaries for x86_64 and aarch64 on the [releases page](https://github.com/metio/pasejo/releases). The image runs as uid 65532 without a shell, reads its configuration from `/etc/pasejo-server/config.toml` and starts `pasejo-server serve`.

Every `pasejo-server` command reads the configuration file that `--config` names, or else the one in the environment variable `PASEJO_SERVER_CONFIG`. Without either, the binary reads `pasejo-server.toml` in its working directory. The image sets `PASEJO_SERVER_CONFIG=/etc/pasejo-server/config.toml`, so commands run in the container read that file.

## Verify the image

Images are signed with cosign keyless by the release workflow:

```sh
cosign verify ghcr.io/metio/pasejo-server:<version> \
  --certificate-identity-regexp '^https://github.com/metio/pasejo/.github/workflows/release.yml@' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

The release binaries are covered by the signed `SHA256SUMS` file of the release.

## Master key

The master key is 32 random bytes in base64url, which `pasejo-server keygen` prints on stdout. The server reads it from `master_key_file` and derives every key it holds itself from it with HKDF-SHA256, so the master key is the only key to back up. Create it once and keep a copy offline:

```sh
podman run --rm ghcr.io/metio/pasejo-server:<version> keygen | podman secret create pasejo-master-key -
```

| Derived key | Use | With a different master key |
|---|---|---|
| Checkpoint key (composite ML-DSA-87 and ECDSA P-384) | Signs the [audit checkpoints](audit.md#checkpoints), the audit tree heads and organization archives with [composite signatures](../organizations/composite-signatures.md#checkpoint-key) | The server signs with a different checkpoint key. Clients pinned the old one: `pasejo server login` refuses a server whose checkpoint key changed, and checkpoints no longer verify against the pinned key |
| Break-glass TOTP key | Encrypts the [break-glass account's](operations.md#break-glass-account) TOTP secret in the database | The server cannot verify the account's codes until `pasejo-server break-glass create` replaces the account |
| Passkey key | Seals passkey ceremonies and the cookie of the [passkey account page](#passkeys) | Ceremonies and account page visits in progress fail; registered passkeys keep working |
| Paper-device key | Authenticates the challenges paper devices sign | Challenges issued before fail; they expire after five minutes anyway |
| Webhook key | Encrypts each organization webhook's signing secret in the database | Deliveries to organization webhooks fail until an admin runs `pasejo org webhook rotate`, which stores a new secret |

No command rotates the master key. Replacing it has every effect of the right-hand column at once, the changed checkpoint key above all, so treat a lost master key as a migration to a new server key rather than a routine rotation.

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

The `[oidc]` table connects the server to an OpenID Connect identity provider:

| Key | Default | Meaning |
|---|---|---|
| `issuer` | required | The provider's issuer URL. The server fetches `<issuer>/.well-known/openid-configuration` on the first sign-in, not at start, and refuses a discovery document that names another issuer. |
| `client_id` | required | The client identifier registered at the provider. |
| `client_secret_file` | none | A file holding the client secret, which the server sends to the token endpoint. Leave it out for a public client: every sign-in uses PKCE either way. |
| `scopes` | `["openid", "email", "profile"]` | The scopes requested at sign-in. The server reads the claims `sub`, `email` (dropped when `email_verified` is false), and `name` or else `preferred_username`. |

The whole `[oidc]` table is optional: a server with [passkeys](#passkeys) enabled signs people in without an identity provider. With neither, every browser sign-in answers that no identity provider is configured.

Register `<public_url>/auth/callback` as the redirect URI at your identity provider. The server listens on `0.0.0.0:8080` unless `listen` says otherwise, and terminates TLS itself when `[tls]` names a `certificate` and a `key`; behind a reverse proxy, list the proxy's networks in `trusted_proxies` so the server takes the client's address from the forwarded headers for audit events, sign-in rate limits and the break-glass networks; see [Limits](operations.md#limits).

The other tables are optional:

| Table | Purpose |
|---|---|
| `[[workload]]` | Workload token issuers, such as a Kubernetes cluster or GitHub Actions, with rules mapping subjects to machine users; see [Machine sign-in](machine-sign-in.md) |
| `[break_glass]` | `enabled` and the `networks` the [break-glass account](operations.md#break-glass-account) may sign in from (loopback by default) |
| `[audit]` | [Checkpoint cadence](audit.md#checkpoints), the least time between two [audit tree heads](audit.md#audit-tree) (`tree_interval_seconds`, 3600 by default), [`retention_days`](audit.md#retention), a [copy of every event on stdout](audit.md#export-to-stdout), the operator's [signed webhook](audit.md#webhook) for every chain, and the URLs organization admins may give their [organization webhooks](audit.md#organization-webhooks) (`org_webhook_targets`: `public`, the default, for `https` to public hosts, or `any`) |
| `[orgs]` | [Who may create organizations](../organizations/members.md#organization-creation): `anyone`, `nobody` or the `listed` `creators`; [founding grants](#founding-grants) add single accounts on top; [`require_pq_wrappings`](../organizations/post-quantum.md#server-wide-requirement) refuses classic wrappings of store keys in every organization |
| `[plans]` | [Plan limits](plans.md#plan-catalog) for seats, devices, stores and storage, the plan new organizations get, and what happens to [lapsed organizations](plans.md#subscription-status) |
| `[billing]` | [Paddle Billing](plans.md#paddle-billing) notifications that set organizations' plans from their subscriptions |
| `[limits]` | [Sign-in attempts per minute and request body sizes](operations.md#limits) |
| `[passkeys]` | [Passkey sign-in and sign-up](#passkeys) on the server's own pages, and who may create an account |
| `[apps]` | `redirect_uris` the Android and iOS apps may return to after signing in (`wtf.metio.pasejo:/auth` by default) |
| `[policy]` | [Organization policies](../organizations/policies.md) every organization on this server is held to, such as `key_protection = "verified"` or `device_approval = "manual"` |
| `metrics_listen` | A separate address serving [Prometheus metrics](operations.md#metrics); the main listener never serves them |

The `[policy]` table takes the keys of `pasejo org policy set` plus `offline_reads` and `device_approval`. The server refuses to start with a key or value it does not know, publishes the table in `GET /v1/server` so clients merge it into every organization's policy, and refuses organization changes that would set a looser value. It enforces `key_protection` when devices enroll and `min_client_version` on every request from a pasejo client. [Policy layers](../organizations/policies.md#policy-layers) describes how the table combines with the organization's own policies and a computer's policy file.

### Sign-in flows

People use a browser to sign in through one of three flows. Each starts on a page of the server, continues on the passkey page when `[passkeys]` is enabled (which links to the identity provider when `[oidc]` is configured, through `/auth/oidc`) or else at the identity provider, and returns to `/auth/callback` from the identity provider:

| Starts at | Started by | Ends with |
|---|---|---|
| `/auth/verify` | `pasejo server login`, which prints the page's address with the device's code (`/auth/verify?user_code=…`); without a code the page asks for one | A page showing the device's label and fingerprint, where the person approves or denies it through `/auth/verify/approve`. The device waits ten minutes for the decision. |
| `/auth/web/start` | The sign-in button of the [browser console](../clients/console/_index.md) | A redirect to `/console/` with a cookie the console exchanges at `/v1/auth/web` for a session |
| `/auth/app/start` | The apps, with a PKCE challenge, a `redirect_uri` from `[apps] redirect_uris` and a `state` | A redirect to the app's redirect URI with a one-time `code` and the `state`, which the app exchanges at `/v1/auth/app` |

A browser sign-in, the console's cookie and an app's code each last ten minutes. The server builds the device page's address and the identity provider's redirect URI from `public_url`, so behind a reverse proxy `public_url` has to be the address browsers reach. It marks its cookies `Secure` when `public_url` uses `https`. Route `/auth/`, `/v1/`, `/console/` and `/scim/v2/` to the server; the passkey pages live under `/auth/` too. `/auth/verify` and `/auth/app/start` count against the sign-in rate limit of the client's address, which needs `trusted_proxies` to be the client's address and not the proxy's. When the identity provider cannot be reached, each flow ends on a "Sign-in unavailable" page.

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

## Organization import

`pasejo-server import FILE --source-key KEY` reads an organization archive that another server exported and writes the organization into this server's database. `KEY` is the exporting server's checkpoint key: the unpadded base64url of its 2689-byte [composite public key](../organizations/composite-signatures.md#checkpoint-key), as `pasejo org export` prints it and as the `key` of `checkpoint_key` in a CLI configuration holds it. The import refuses a key in any other form and an archive that key did not sign. An admin exports on a computer with the CLI, and the operator runs the import where `pasejo-server` reads the new server's configuration:

```sh
key=$(pasejo org export --output acme.json)
pasejo-server import acme.json --source-key "$key"
```

The import signs the archive's checkpoints again with this server's checkpoint key, records an `org.import` event naming the source key, and prints the organization, its genesis hash, the number of stores and audit events, and this server's checkpoint key. It refuses an organization or store that exists on this server already, and a user that exists here with another identity.

[Moving an organization](moving.md) describes the archive, every check of the import and what admins set up again afterwards.

## Founding grants

A founding grant lets one account create organizations whatever `[orgs]` allows, `creation = "nobody"` included. It names the account by its identifier, which makes it the way to let a passkey account found an organization on a server that lists `creators`: a passkey account has no email address the list could match. A person whose account may not create organizations finds its identifier on the start screen of the [browser console](../clients/console/_index.md#founding-an-organization), next to a **Copy** button, and passes it to you.

```sh
podman exec pasejo-server pasejo-server founding allow 6f1c0b9e2d4a48c7a3e5b0f19d2c7e84
podman exec pasejo-server pasejo-server founding list
podman exec pasejo-server pasejo-server founding revoke 6f1c0b9e2d4a48c7a3e5b0f19d2c7e84
```

`founding allow` refuses an identifier that no account on the server has, and reports an account that already holds a grant without changing anything. `founding list` prints one line per grant, the account's identifier and the time of the grant separated by a tab, oldest grant first. `founding revoke` takes the grant back. Organizations the account already created stay as they are, and the account keeps whatever right `[orgs]` gives it. Against a server with one account, the commands print:

```text
$ pasejo-server founding allow 6f1c0b9e2d4a48c7a3e5b0f19d2c7e84
6f1c0b9e2d4a48c7a3e5b0f19d2c7e84 may found organizations
$ pasejo-server founding allow 6f1c0b9e2d4a48c7a3e5b0f19d2c7e84
6f1c0b9e2d4a48c7a3e5b0f19d2c7e84 already may found organizations
$ pasejo-server founding list
6f1c0b9e2d4a48c7a3e5b0f19d2c7e84	2026-12-05T12:59:43.522Z
$ pasejo-server founding revoke 6f1c0b9e2d4a48c7a3e5b0f19d2c7e84
revoked the founding grant of 6f1c0b9e2d4a48c7a3e5b0f19d2c7e84
$ pasejo-server founding revoke 6f1c0b9e2d4a48c7a3e5b0f19d2c7e84
6f1c0b9e2d4a48c7a3e5b0f19d2c7e84 had no founding grant
$ pasejo-server founding allow 0123456789abcdef0123456789abcdef
error: no account 0123456789abcdef0123456789abcdef
```

Each grant and each revocation that changed something is recorded in the `server` chain of the [audit trail](audit.md#chains-and-events) as `founding.allow` or `founding.revoke`, with the account's identifier as its detail. A grant leaves the plan limit [`orgs_per_account`](plans.md#plan-catalog) in force: the server still refuses a further organization once the account founded that many.

## Next steps

Register a device with `pasejo server login <public_url>` and create an organization with `pasejo org create`; see [pasejo server](../commands/pasejo-cmd-server.md) and [pasejo org](../commands/pasejo-cmd-org.md). The [browser console](../clients/console/_index.md) is served at `<public_url>/console/` and creates an organization as well, with the browser as its first device; see [Founding an organization](../clients/console/_index.md#founding-an-organization) and [Organization creation](../organizations/members.md#organization-creation). To sign in CI jobs and other machines without a person, see [Machine sign-in](machine-sign-in.md). [Members and roles](../organizations/members.md) describes who may do what in an organization, and [Devices](../organizations/devices.md) how devices are approved. To serve secrets to Kubernetes, see [External Secrets bridge](../integrations/external-secrets.md).
