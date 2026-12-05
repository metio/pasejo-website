---
title: "Operations"
description: "Break-glass access, the emergency sign-in window, running several replicas, limits, security headers, metrics and logs of pasejo-server."
weight: 5
---

`pasejo-server` keeps all shared state in its database, so several replicas on one PostgreSQL database serve the same organizations. When the identity provider is down, the break-glass account lets an operator suspend users, end sessions and open an emergency window in which enrolled devices sign in with their device keys alone. The break-glass account never reads a secret, a secret or store name, or a membership log.

## Break-glass account

The break-glass account is a local account with a password and a TOTP code, independent of the identity provider. Its sign-in is off until the configuration turns it on, and it is allowed only from the listed networks, loopback by default:

```toml
[break_glass]
enabled = true
networks = ["127.0.0.0/8", "::1/128", "10.20.0.0/16"]
```

Create the account on the server host. `create` prints the password, the TOTP secret and an `otpauth://` URI once; running it again for the same username replaces the account and its credentials. The username defaults to `break-glass`:

```sh
pasejo-server break-glass create [USERNAME]
pasejo-server break-glass disable [USERNAME]
```

`disable` keeps the account and refuses its sign-ins until `create` replaces it. Both commands record an audit event. The server stores the password as an Argon2id hash and the TOTP secret encrypted with a key derived from the [master key](server.md#master-key), so a server with a different master key cannot verify the account's codes.

Sign in on `<public_url>/console/break-glass.html`, which the [browser console](../clients/console/_index.md#break-glass-access) links from its sign-in screen. The CLI has no break-glass commands; the page is the client for everything below.

- **Codes.** The TOTP codes have six digits and a 30-second period. The server accepts the code of the current period and of the periods on either side, and each code works once.
- **Lockout.** Five failed sign-ins in a row lock the account for 15 minutes. The failure count and the lock live in the database, so they hold across replicas. An unknown or disabled account answers like wrong credentials.
- **Rate limit.** Break-glass sign-ins also count against `[limits] auth_per_minute` per client address.
- **Session.** A break-glass session lasts 15 minutes. Sign in again when it ends.
- **Audit.** Every sign-in, refused or not, and every action is an audit event in the [server-wide chain](audit.md#chains-and-events). The [audit webhook](audit.md#webhook) marks a batch with `"alert": true` when it holds a successful break-glass sign-in.

The signed-in page lists every user and machine on the server and every organization by name and identifier, and offers these actions per user:

| Action | Effect |
|---|---|
| Suspend | Marks the user inactive server-wide and revokes all of their sessions. A suspended user cannot sign in, and every request on a remaining session is refused. Organization memberships and devices stay in the membership logs. |
| Reactivate | Marks the user active again. They sign in anew; revoked sessions stay revoked. |
| End sessions | Revokes all of the user's sessions without suspending them, so they have to sign in again. |

The page also [verifies](audit.md#verification) the server-wide audit trail against the server's checkpoint key.

## Emergency sign-in window

While the window is open, a device that is active in some organization's membership log signs in with its device key, without the identity provider. No new device can register this way, and a suspended user is refused.

Open the window from the break-glass page for a number of hours, at most 24. Opening it again replaces the end time. Closing it, which is the same request with zero hours, also revokes every emergency session at once. The window's end lives in the database, so every replica honours it.

People sign in from a device registered earlier:

```sh
pasejo server login https://pasejo.example.com --emergency
```

The CLI checks that the server still signs with the checkpoint key pinned at registration before it signs in. Only the command line signs in with a device key during the window; the Android app and the browser console have no emergency sign-in. An emergency session lasts at most one hour and never past the window's end; sign in again for more time while the window stays open. Each emergency sign-in counts against the sign-in rate limit and is audited, and a sign-in while the window is closed is audited as refused. Emergency sign-ins also honour an organization's [allowed networks](../organizations/policies.md#policies-the-server-enforces).

## Several replicas

Run several replicas only on PostgreSQL; a SQLite database is a file on one host. Every replica reads the same configuration and master key, so all of them sign with the same checkpoint key. A load balancer needs no session affinity:

- Sessions, request nonces, sign-in flows, the break-glass account and its lockout, and the emergency window are rows in the database. A session created on one replica works on all of them, and a [request proof](audit.md#request-proofs) replayed against another replica is refused.
- Each replica caches the replayed membership logs and refreshes an organization's log when the stored head has moved. Two replicas appending to the same log at once cannot both win: the database's key on the sequence number refuses the second, and the client retries.
- Audit events of a chain are serialized through a row lock on the chain's head.
- Each replica runs the maintenance round every minute: due audit checkpoints, removal of expired sessions, nonces and sign-in flows, and audit pruning when [`retention_days`](audit.md#retention) is set. A checkpoint for the same position is written once, because the database's key refuses a second one; the replica that lost logs a failed maintenance round and continues a minute later.
- Each replica also runs the audit webhook delivery. Replicas do not divide the work between them, so the receiver can get a batch more than once and should deduplicate events by chain and sequence number.
- On start, each replica applies outstanding migrations under a PostgreSQL advisory lock, so replicas starting together apply each migration once.
- The sign-in rate limit and the metrics counters live in each process. A client spread over N replicas can make up to N times `auth_per_minute` sign-in attempts per minute, and each replica reports its own counters.

On SIGTERM or SIGINT the server stops accepting connections and gives open requests 20 seconds to finish.

## Limits

```toml
[limits]
auth_per_minute = 30
body_bytes = 1048576
commit_body_bytes = 33554432
```

| Key | Default | Applies to |
|---|---|---|
| `auth_per_minute` | `30` | Sign-in requests per client address and minute, counted in fixed one-minute windows. Device, browser, app, workload and emergency sign-ins share one count, break-glass sign-ins have their own, and the device verification page and the start of an app sign-in share a third. Above the limit, the API answers `rate_limited` and the pages answer 429. |
| `body_bytes` | 1 MiB | Request bodies on every route except commits |
| `commit_body_bytes` | 32 MiB | Request bodies of store commits |

The client address comes from the connection, or from `X-Forwarded-For` when the connection comes from a network in `trusted_proxies`: the server takes the right-most forwarded address outside those networks. Without `trusted_proxies` behind a reverse proxy, every client shares the proxy's address and its rate limit.

## Security headers

Every response carries `X-Content-Type-Options: nosniff` and `Cache-Control: no-store` unless the route sets its own cache policy. When `public_url` uses `https`, every response also carries `Strict-Transport-Security: max-age=63072000; includeSubDomains`, also when a reverse proxy terminates TLS. The browser console and the server's sign-in pages add a `Content-Security-Policy` that loads nothing from other origins and forbids framing, plus `Referrer-Policy: no-referrer`.

## Metrics

Metrics are served only when `metrics_listen` names an address, such as `metrics_listen = "0.0.0.0:9090"`, and only there, on `/metrics` in the Prometheus text format. All counters start at zero when the process starts.

| Metric | Meaning |
|---|---|
| `pasejo_requests_total{class="1xx"…"5xx"}` | HTTP requests by status class |
| `pasejo_audit_events_total` | Audit events recorded |
| `pasejo_refusals_total` | Audit events whose outcome is not `ok`, such as refused requests and failed sign-ins |
| `pasejo_commits_total` | Accepted store commits |
| `pasejo_object_reads_total` | Secret objects served |

## Logs

The server writes JSON log lines to stderr, one per request with method, path without the query string, and status, at the level `RUST_LOG` selects (`info` by default). The [audit trail](audit.md), not the log, is the record of who did what.
