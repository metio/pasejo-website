---
title: "Audit trail"
description: "What pasejo-server records, how clients verify it, and how to export, retain and check the trail."
weight: 4
---

`pasejo-server` records every access in hash-chained audit events and signs checkpoints over each chain with a key that clients pin. Admins and auditors can recompute an organization's chain and check every checkpoint with `pasejo audit verify`, so a server that drops, reorders or alters events fails verification instead of serving a quiet edit. Every event can also leave the server as it is written, on stdout or through a signed webhook, so a copy outside the server's database exists before anyone could tamper with it.

## Chains and events

Each organization has a chain of its own, named after the organization's identifier. Events outside any organization, such as `server.start`, break-glass administration and refused requests that name no known organization, go to a separate chain named `server`.

An event carries a sequence number that starts at 1 in each chain, the time in milliseconds since the Unix epoch, the organization, the acting user and device, the session kind (`person`, `machine`, `break-glass` or `emergency`), the client's address and user agent, the action, the store, object and version it touched, the outcome (`ok` or `denied`) and a free-text detail. Its `hash` is the SHA-256 of the previous event's hash followed by the JSON serialization of every other field, in that order. The first event of a chain follows a hash of 32 zero bytes. Hashes are base64url without padding, identifiers are 32 lowercase hexadecimal characters.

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

Other actions include `auth.oidc`, `auth.workload`, `auth.emergency`, `device.enroll`, `log.append`, `log.propose`, `commit`, `object.write`, `object.delete`, `keys.read`, `index.read`, `lookup.read`, `recovery.export`, `review.create`, `review.decide`, `scim.token.create`, `checkpoint.cosign`, `break-glass.login` and `object.read.offline`. The last one records reads a device reported from its offline copy while the organization allows offline reads.

## Checkpoints

A checkpoint is the server's signed statement that a chain reached a sequence number with a given hash, and, for an organization, which membership log head was current at that moment. The server signs it with its checkpoint key, a hybrid key of Ed25519 and ML-DSA-65 that it derives from the [master key](server.md#master-key), so every checkpoint carries both signatures. `pasejo server login` pins that key when a device first registers and refuses a server that later presents a different one. `GET /v1/server` publishes the Ed25519 half as `checkpoint_key` and the ML-DSA-65 half in `checkpoint_endorsement`, signed by the Ed25519 half, so a device that pinned only the Ed25519 half can pin the other one; see [Hybrid checkpoints](../organizations/hybrid-signatures.md#hybrid-checkpoints).

The server writes a checkpoint for a chain when either condition in `[audit]` holds:

| Key | Default | Meaning |
|---|---|---|
| `checkpoint_every` | `1000` | Events since the chain's last checkpoint that trigger a new one at once. Must be positive. |
| `checkpoint_interval_seconds` | `3600` | Age of the last checkpoint after which a chain with newer events gets one. The server checks this once a minute. |

Admins and auditors see every checkpoint nobody in the organization has co-signed yet as a [pending action](../clients/console/everyday-use.md#pending-actions). `pasejo org actions --run` co-signs it with the device's key after checking the server's signature and that the checkpoint's log head is one the device has seen. In the browser console, **Run** beside the checkpoint co-signs it with the browser's key. Co-signatures from members' devices make a checkpoint a statement of the organization as well as of the server.

## Verification

`pasejo audit verify` fetches the organization's checkpoints and events and fails when any of the following does not hold:

- every checkpoint verifies under the pinned checkpoint key, a hybrid checkpoint under both halves, no classic checkpoint follows a hybrid one, and every checkpoint names this organization and its own position;
- every checkpoint's log head is part of the membership log the client verified, and every co-signature verifies under the key of a device that log names;
- the events form an unbroken chain: consecutive sequence numbers, each `prev_hash` equal to the previous event's `hash`, each `hash` recomputed from the event's fields;
- every checkpoint at a sequence number the events cover carries that event's hash.

The client remembers the last event it verified, per organization, in its data directory, and the next run checks only what came after. When events between that point and the server's first remaining event are missing, verification fails. `pasejo audit log` prints the events, optionally limited to one store with `--store` or to events after a sequence number with `--since`, and names the periods in which offline reads were allowed. Both commands need the admin or auditor [role](../organizations/members.md#roles); see [pasejo audit](../commands/pasejo-cmd-audit.md).

The [browser console](../clients/console/everyday-use.md#audit-log) runs the same checks in its audit view. The [break-glass page](operations.md#break-glass-account) at `<public_url>/console/break-glass.html` verifies the `server` chain against its checkpoints, which only break-glass sessions may read through `GET /v1/audit` and `GET /v1/audit/checkpoints`, and pins the checkpoint key in the browser when the browser allows it.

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

`alert` is `true` when the batch contains a successful `break-glass.login`. Such a sign-in also wakes the delivery at once; otherwise an idle server looks for new events every five seconds.

Two headers authenticate the request. `pasejo-timestamp` holds the sending time in milliseconds since the Unix epoch, and `pasejo-signature` holds `sha256=` followed by the lowercase hexadecimal HMAC-SHA256, keyed with the secret, of the timestamp, a `.` and the raw body. A receiver recomputes the HMAC over the exact bytes it received, compares it in constant time and rejects timestamps too far from its own clock:

```python
import hashlib, hmac

def verify(secret: bytes, timestamp: str, body: bytes, signature: str) -> bool:
    expected = "sha256=" + hmac.new(secret, timestamp.encode() + b"." + body, hashlib.sha256).hexdigest()
    return hmac.compare_digest(expected, signature)
```

The server keeps a delivery position per chain and advances it only after a 2xx answer. A failed delivery is retried with a delay that starts at one second and doubles up to five minutes, and events are never skipped. A batch the receiver accepted can arrive again when the server could not record its position, and every replica of a [multi-replica deployment](operations.md#several-replicas) runs the delivery, so treat delivery as at least once and drop events whose chain and `seq` you already hold.

## Retention

Events stay in the database until you prune them. With `retention_days` in `[audit]`, the server prunes once a minute; `pasejo-server audit prune --days <n>` prunes once from the command line.

Pruning keeps every chain verifiable. For each chain it finds the newest checkpoint written before the cut-off, removes the events up to that checkpoint that are older than the cut-off and the checkpoints before it, and keeps that checkpoint and everything after it. A chain with no checkpoint older than the cut-off keeps all its events. A client verifying from scratch then starts at the kept checkpoint, whose signed hash vouches for the first remaining event. Export the events before they age out if you need them longer than the retention period.

## Request proofs

Every authenticated API request is signed by the [device](../organizations/devices.md#device-keys) the session belongs to, so a session token alone authorizes nothing. A client sends the token as `Authorization: Pasejo <token>` together with three headers: `pasejo-timestamp` (milliseconds since the Unix epoch), `pasejo-nonce` (16 random bytes, base64url) and `pasejo-proof`, a signature by the device's key over the method, the path and query, the timestamp, the nonce, and the SHA-256 hashes of the body and of the token. A classic device signs the proof with Ed25519; a hybrid device sends the composite ML-DSA-65 and Ed25519 signature of RFC 10073, and a session bound to a hybrid key accepts only hybrid proofs.

The server refuses a request whose timestamp is more than 60 seconds away from its clock, whose signature does not verify under the key the session is bound to, or whose nonce it accepted before within twice that window. Nonces live in the database, so every replica refuses a replay. A copied token or a replayed request therefore fails, and the audit event of each request names the device that signed it.

## Names-only devices

[Browser console](../clients/console/_index.md#browser-keys) devices can see the names of secrets and stores, never their values. Each store epoch has a names key, which encrypts the index, and a data key, which encrypts the values. Devices of members with a grant on a store receive both keys when they are CLI, Android or bridge devices, and only the names key when they are browser devices. Admins and auditors receive the names key of every store on all their devices, so they can review an organization's contents without a grant.

The server enforces the split as well: it refuses lookup and object reads from a device that holds only the names key, and refuses wrappings carrying a data key uploaded by such a device. The console rejects any wrapping it receives that carries a data key.
