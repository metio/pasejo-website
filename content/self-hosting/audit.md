---
title: "Audit trail"
description: "What pasejo-server records, how clients verify it, and how to export, retain and check the trail."
weight: 4
---

`pasejo-server` records every access in hash-chained audit events, signs checkpoints over each chain and signs tree heads over the heads of all chains, all with a key that clients pin. Admins and auditors can recompute an organization's chain, check every checkpoint and the chain's place in the latest tree head with `pasejo audit verify`, and every person can do the same for the trail of their own account with `pasejo audit account`. A server that drops, reorders or alters events, or rolls a chain back after a client saw it, fails verification instead of serving a quiet edit. Every event can also leave the server as it is written, on stdout or through a signed webhook, so a copy outside the server's database exists before anyone could tamper with it.

## Chains and events

The server keeps three kinds of chains:

- Each organization has a chain of its own, named after the organization's identifier.
- Each account has a chain named `account:` followed by the user identifier. It holds the events outside any organization that the person or machine caused, such as sign-ins.
- Events that name neither an organization nor a user, such as `server.start`, break-glass administration and refused requests that name no known organization or account, go to the operator's chain, named `server`.

An event carries a sequence number that starts at 1 in each chain, the time in milliseconds since the Unix epoch, the organization, the acting user and device, the session kind (`person`, `machine`, `break-glass`, `emergency` or `paper`), the client's address and user agent, the action, the store, object and version it touched, the outcome (`ok` or `denied`) and a free-text detail. Its `hash` is the SHA-256 of the previous event's hash followed by the JSON serialization of every other field, in that order. The first event of a chain follows a hash of 32 zero bytes. Hashes are base64url without padding, identifiers are 32 lowercase hexadecimal characters.

```json
{
  "seq": 42,
  "time": 1796083200000,
  "org": "0f1e2d3c4b5a69788796a5b4c3d2e1f0",
  "actor_user": "1a2b3c4d5e6f708192a3b4c5d6e7f809",
  "actor_device": "9f8e7d6c5b4a39281706f5e4d3c2b1a0",
  "session_kind": "person",
  "ip": "192.0.2.10",
  "user_agent": "…",
  "action": "object.read",
  "store": "aa00bb11cc22dd33ee44ff5566778899",
  "object": "11223344556677889900aabbccddeeff",
  "version": 3,
  "outcome": "ok",
  "detail": null,
  "prev_hash": "…",
  "hash": "…"
}
```

The server writes the event before it answers. Every object a client reads produces its own `object.read` event before the server releases the ciphertext, and a request fails when its event cannot be stored. Refused requests on `/v1/`, `/scim/` and `/auth/` are recorded as `request.refused` with the method, path, status and error code in `detail`; requests to other paths are left out, so scanners probing for files cannot fill the chain. Reading the audit trail is itself recorded as `audit.read`.

Other actions include `auth.oidc`, `auth.workload`, `auth.emergency`, `auth.paper`, `device.enroll`, `log.append`, `log.propose`, `commit`, `object.write`, `object.delete`, `keys.read`, `index.read`, `lookup.read`, `recovery.export`, `review.create`, `review.decide`, `scim.token.create`, `checkpoint.cosign`, `break-glass.login` and `object.read.offline`. The last one records reads a device reported from its offline copy while the organization allows offline reads.

## Checkpoints

A checkpoint is the server's signed statement that a chain reached a sequence number with a given hash, and, for an organization, which membership log head was current at that moment. The server signs it with its checkpoint key, a hybrid key of Ed25519 and ML-DSA-65 that it derives from the [master key](server.md#master-key), so every checkpoint carries both signatures. `pasejo server login` pins that key when a device first registers and refuses a server that later presents a different one. `GET /v1/server` publishes the Ed25519 half as `checkpoint_key` and the ML-DSA-65 half in `checkpoint_endorsement`, signed by the Ed25519 half, so a device that pinned only the Ed25519 half can pin the other one; see [Hybrid checkpoints](../organizations/hybrid-signatures.md#hybrid-checkpoints).

The server writes a checkpoint for a chain when either condition in `[audit]` holds:

| Key | Default | Meaning |
|---|---|---|
| `checkpoint_every` | `1000` | Events since the chain's last checkpoint that trigger a new one at once. Must be positive. |
| `checkpoint_interval_seconds` | `3600` | Age of the last checkpoint after which a chain with newer events gets one. The server checks this once a minute. |

Admins and auditors see every checkpoint nobody in the organization has co-signed yet as a [pending action](../clients/console/everyday-use.md#pending-actions). `pasejo org actions --run` co-signs it with the device's key after checking the server's signature and that the checkpoint's log head is one the device has seen. In the browser console, **Run** beside the checkpoint co-signs it with the browser's key. Co-signatures from members' devices make a checkpoint a statement of the organization as well as of the server.

## Audit tree

A tree head is the server's signed statement about every chain at once. The server takes the head of each chain, organization, account and operator chains alike, as one leaf (the chain's name, its last sequence number and its last hash), sorts the leaves by chain name and builds a Merkle tree over them, hashing leaves and inner nodes as RFC 9162 does. The signed payload holds the tree head's own sequence number, the time, the number of chains, the root and the SHA-256 of the previous tree head's payload, so the tree heads form a chain of their own. The server signs it with the checkpoint key.

A client reads only its own chain and an inclusion proof that places the chain's leaf under the root, so it learns nothing about other organizations' or accounts' events. The tree heads themselves name no chain, only roots and sizes.

| Key | Default | Meaning |
|---|---|---|
| `tree_interval_seconds` | `3600` | Least time between two tree heads. |

The server looks once a minute whether a tree head is due. The first one is signed as soon as any chain exists; after that, a new one is signed once the latest is older than `tree_interval_seconds` and at least one chain moved since. A chain that started after the latest tree head is part of none until the next one.

| Route | Answers | For |
|---|---|---|
| `GET /v1/audit/trees` | Signed tree heads after `since`, up to `until` | Every signed-in session |
| `GET /v1/orgs/{org}/audit/tree` | The latest tree head and the inclusion proof of the organization's chain | The organization's devices |
| `GET /v1/me/audit/tree` | The latest tree head and the inclusion proof of the session's account chain | The signed-in account |
| `GET /v1/audit/tree` | The latest tree head and the inclusion proof of the `server` chain, or of an account chain named in `chain` | Break-glass sessions |

## Verification

`pasejo audit verify` fetches the organization's checkpoints and events and fails when any of the following does not hold:

- every checkpoint verifies under the pinned checkpoint key, a hybrid checkpoint under both halves, no classic checkpoint follows a hybrid one, and every checkpoint names this organization and its own position;
- every checkpoint's log head is part of the membership log the client verified, and every co-signature verifies under the key of a device that log names;
- the events form an unbroken chain: consecutive sequence numbers, each `prev_hash` equal to the previous event's `hash`, each `hash` recomputed from the event's fields;
- every checkpoint at a sequence number the events cover carries that event's hash.

It then checks the chain's place in the server's latest tree head:

- every tree head carries the server's signature under the pinned key, and each one after the pinned tree head follows its predecessor by sequence number and names its digest;
- the inclusion proof is for this chain and places its leaf under the latest root;
- once a tree head included the chain, every later one includes it too, and its leaf never moves back: an equal sequence number has to carry the same hash;
- the leaf is no further than the events the server returned, and within them it names the event's hash.

On success the command prints how many events and checkpoints it verified and either "The chain up to event N is part of audit tree head M." or, for a chain younger than the latest tree head or a server that has signed none yet, "The server has signed no audit tree head that includes this chain yet."

The client remembers the last event it verified and the tree head and leaf it accepted, in `servers/<device>/audit/<organization id>.json` under its data directory, and the next run checks only what came after and holds the server to that tree head. When events between that point and the server's first remaining event are missing, verification fails. A first run, or a run on another computer, has no pin, so it trusts the latest tree head the server shows it; the guarantee builds up from the first verification onwards. Clients do not exchange their pins, so a server that showed different sequences of tree heads to clients that never verify against each other's pins is not caught by the check alone.

`pasejo audit account` prints the events of the signed-in account's chain (`GET /v1/me/audit`) and verifies that chain the same way, against `GET /v1/me/audit/checkpoints` and `GET /v1/me/audit/tree`, with checkpoints that must name the account's chain and no organization. It keeps its position and pin in `account.json` next to the organization files, and every person may run it for their own account. `pasejo audit log` prints the events, optionally limited to one store with `--store` or to events after a sequence number with `--since`, and names the periods in which offline reads were allowed. Both commands need the admin or auditor [role](../organizations/members.md#roles); see [pasejo audit](../commands/pasejo-cmd-audit.md).

The [browser console](../clients/console/everyday-use.md#audit-log) runs the same checks in its audit view, including the chain's place in the latest tree head, and pins the tree head per chain in the browser's IndexedDB. The [break-glass page](operations.md#break-glass-account) at `<public_url>/console/break-glass.html` verifies the `server` chain against its checkpoints and the latest tree head, which only break-glass sessions may read through `GET /v1/audit`, `GET /v1/audit/checkpoints` and `GET /v1/audit/tree`. It pins the checkpoint key and the tree head in the browser when the browser keeps data; otherwise it shows the checkpoint key, so you can compare it with `checkpoint_key` in a CLI configuration. The same three routes return an account's chain to break-glass sessions when the request names it in `chain`, as `chain=account:<user>`.

## Export to stdout

With `stdout = true` in `[audit]`, the server prints every event as one JSON line on stdout once its transaction has committed. The server's own logs go to stderr, so a log collector can read the audit events from stdout alone. The lines carry `seq`, `prev_hash` and `hash`, so a collector can check the chain itself.

## Webhook

The server delivers events to an HTTP endpoint when `[audit.webhook]` is set:

```toml
[audit.webhook]
url = "https://siem.example.com/pasejo"
secret_file = "/etc/pasejo-server/webhook-secret"
batch = 100
```

`url` and `secret_file` are required; `batch` caps the events per request and defaults to 100. The server reads the secret once at start and trims surrounding whitespace. When it cannot read the file, it logs an error and serves without the webhook.

Each request is a `POST` with a JSON body holding one chain's events in order:

```json
{"chain": "0f1e2d3c4b5a69788796a5b4c3d2e1f0", "alert": false, "events": [ … ]}
```

Each event carries the fields described in [Chains and events](#chains-and-events) plus an `id`, the chain name and the sequence number joined by a colon (`0f1e2d3c4b5a69788796a5b4c3d2e1f0:42`, `server:7`, `account:<user>:3`).

`alert` is `true` when the batch contains a successful `break-glass.login` or a successful `auth.paper`, the sign-in of a [paper device](../organizations/paper-devices.md). Such a sign-in also wakes the delivery at once; otherwise an idle server looks for new events every five seconds.

Two headers authenticate the request. `pasejo-timestamp` holds the sending time in milliseconds since the Unix epoch, and `pasejo-signature` holds `sha256=` followed by the lowercase hexadecimal HMAC-SHA256, keyed with the secret, of the timestamp, a `.` and the raw body. A receiver recomputes the HMAC over the exact bytes it received, compares it in constant time and rejects timestamps too far from its own clock:

```python
import hashlib, hmac

def verify(secret: bytes, timestamp: str, body: bytes, signature: str) -> bool:
    expected = "sha256=" + hmac.new(secret, timestamp.encode() + b"." + body, hashlib.sha256).hexdigest()
    return hmac.compare_digest(expected, signature)
```

The server keeps a delivery position per chain and advances it only after a 2xx answer. A failed delivery is retried with a delay that starts at one second and doubles up to five minutes, and events are never skipped. A batch the receiver accepted can arrive again when the server could not record its position, and every replica of a [multi-replica deployment](operations.md#several-replicas) runs the delivery, so treat delivery as at least once. The `id` of an event stays the same across retries: drop events whose `id` you already hold.

## Organization webhooks

Admins of an organization can point their organization's chain at a webhook of their own with [`pasejo org webhook set`](../commands/pasejo-cmd-org.md#webhook). The webhook receives that organization's events only, in the same body with the same `id` per event and the same two headers as the operator's webhook. The server generates the signing secret, shows it to the admin once and keeps it sealed with a key derived from the [master key](server.md#master-key). Each organization's delivery backs off on its own, starting at one second and doubling up to five minutes, so one failing receiver does not hold up the others; the server looks for new events every five seconds.

`org_webhook_targets` in `[audit]` bounds the URLs admins may set:

| Value | Accepted URLs |
|---|---|
| `public` (default) | `https` URLs naming a public host. Host names without a dot and names ending in `localhost`, `local`, `internal`, `localdomain`, `home.arpa` or `lan` are refused, as are loopback, private, link-local, shared, reserved, documentation and multicast addresses. When it connects, the server resolves the host and uses only its public addresses, so a name that resolves to an internal address is refused as well. |
| `any` | `http` and `https` URLs naming any host, for servers whose operator runs receivers on their own network. |

URLs with a user name or password, and URLs longer than 2048 bytes, are refused in both modes. The server checks the stored URL again before every delivery, so switching to `public` stops deliveries to webhooks that no longer qualify; they fail and are retried. Deliveries to organization webhooks never follow redirects: a redirect counts as a refused batch.

## Retention

Events stay in the database until you prune them. With `retention_days` in `[audit]`, the server prunes once a minute; `pasejo-server audit prune --days <n>` prunes once from the command line.

Pruning keeps every chain verifiable. For each chain it finds the newest checkpoint written before the cut-off, removes the events up to that checkpoint that are older than the cut-off and the checkpoints before it, and keeps that checkpoint and everything after it. A chain with no checkpoint older than the cut-off keeps all its events. A client verifying from scratch then starts at the kept checkpoint, whose signed hash vouches for the first remaining event. Export the events before they age out if you need them longer than the retention period.

## Request proofs

Every authenticated API request is signed by the [device](../organizations/devices.md#device-keys) the session belongs to, so a session token alone authorizes nothing. A client sends the token as `Authorization: Pasejo <token>` together with three headers: `pasejo-timestamp` (milliseconds since the Unix epoch), `pasejo-nonce` (16 random bytes, base64url) and `pasejo-proof`, a signature by the device's key over the method, the path and query, the timestamp, the nonce, and the SHA-256 hashes of the body and of the token. A classic device signs the proof with Ed25519; a hybrid device sends the composite ML-DSA-65 and Ed25519 signature of RFC 10073, and a session bound to a hybrid key accepts only hybrid proofs.

The server refuses a request whose timestamp is more than 60 seconds away from its clock, whose signature does not verify under the key the session is bound to, or whose nonce it accepted before within twice that window. Nonces live in the database, so every replica refuses a replay. A copied token or a replayed request therefore fails, and the audit event of each request names the device that signed it.

## Names-only devices

[Browser console](../clients/console/_index.md#browser-keys) devices can see the names of secrets and stores, never their values. Each store epoch has a names key, which encrypts the index, and a data key, which encrypts the values. Devices of members with a grant on a store receive both keys when they are CLI, Android or bridge devices, and only the names key when they are browser devices. Admins and auditors receive the names key of every store on all their devices, so they can review an organization's contents without a grant.

The server enforces the split as well: it refuses lookup and object reads from a device that holds only the names key, and refuses wrappings carrying a data key uploaded by such a device. The console rejects any wrapping it receives that carries a data key.
