---
title: "Hybrid signatures"
description: "Sign the membership log, store indexes and requests with Ed25519 and ML-DSA-65 together, move classic devices to hybrid keys and require hybrid signatures in an organization."
weight: 6
---

An organization that requires hybrid signatures accepts a membership log entry or a store index only when it carries an Ed25519 signature and an ML-DSA-65 signature from a device holding both keys, so forging one takes breaking both algorithms, the post-quantum ML-DSA-65 included. New devices and organizations are hybrid from the start. An organization with devices that still sign with Ed25519 alone moves in three steps: every classic device adds an ML-DSA-65 key or is revoked, an admin runs `pasejo org require-hybrid`, and the admin shares the organization's new fingerprint with everybody who joins later.

## Classic and hybrid devices

A device signs with the signing key its record in the membership log names: a classic device with Ed25519, a hybrid device with Ed25519 and ML-DSA-65 over the same message, following the composite ML-DSA construction `id-MLDSA65-Ed25519-SHA512` of RFC 10073. Both halves have to verify, and the Ed25519 half of a hybrid signature does not verify as a classic signature on its own, so stripping the ML-DSA-65 half does not turn a hybrid signature into a valid classic one. A hybrid device signs everything with both keys: its log entries, the store indexes it writes, its audit checkpoint co-signatures and the [request proof](../self-hosting/audit.md#request-proofs) of every API request.

| Client | New devices | Devices created with an Ed25519 key only |
|---|---|---|
| CLI | `pasejo server login` creates both keys | add the ML-DSA-65 key with `pasejo org upgrade-key` |
| Browser console | both keys | the console adds the ML-DSA-65 key on its next load and records it in every organization it opens |
| Android app | both keys | the app adds the ML-DSA-65 key and records it |
| Kubernetes bridge | `pasejo-bridge keygen` writes both keys | write an upgraded device file with `pasejo-bridge upgrade-key`; see [External Secrets bridge](../self-hosting/external-secrets.md#hybrid-signing-key) |
| Paper device | `pasejo org paper-device create` writes both keys | none |

An organization whose first device is hybrid requires hybrid signatures from its first log entry on, so `pasejo org create` on a CLI device created by `server login` makes a hybrid organization, and nothing below applies to it.

A device's [fingerprint](devices.md#fingerprints-and-approval) covers its ML-DSA-65 key, so adding the key changes the fingerprint `pasejo org devices` lists for the device.

## Upgrading a CLI device

`pasejo org upgrade-key` gives the CLI device an ML-DSA-65 key and records it in the organization's membership log with a `device.signing` entry, which the new hybrid key signs as proof that the device holds it:

```shell
pasejo org upgrade-key --org <organization>
```

It prints the device's new fingerprint:

```text
This device now signs with Ed25519 and ML-DSA-65. Its new fingerprint is <fingerprint>.
```

The key is written to `signing-ml-dsa.key` next to the device's Ed25519 key in the data directory before anything reaches the server, so a run that fails halfway is repeated with the same key, and a repeated run after a successful one changes nothing. A device that belongs to several organizations on the same server records its key in each of them: run the command once per organization with `--org`.

A device can record its ML-DSA-65 key only while the organization still admits classic signers. Once it requires hybrid signatures, a classic device can no longer sign anything there. Revoke it with `pasejo org revoke`; its owner then removes the old keys with `pasejo server logout --forget`, creates a new device with `pasejo server login`, and joins again with `pasejo org join`.

## Requiring hybrid signatures

`pasejo org require-hybrid` records an `org.hybrid` entry in the membership log. Only an admin may run it, and with two-admin approval turned on (`pasejo org settings --two-admin true`) it creates a proposal that a second admin signs with `pasejo org cosign`. The command refuses while any active device still signs with Ed25519 alone and names those devices:

```text
These devices still sign with Ed25519 alone: <devices>. Run `pasejo org upgrade-key` on each of them, or revoke them, first.
```

The `org.hybrid` entry and every entry after it carry only hybrid signatures by hybrid devices, and so does every store index written against a log head from that entry on. Clients and the server refuse anything else, including the addition of a classic device and a later `device.signing` entry. No log entry turns the requirement off again.

## Organization fingerprint after the switch

Once the organization requires hybrid signatures, its fingerprint is the hash of the `org.hybrid` entry, the anchor, in place of the hash of its first entry. That entry's hash commits to every entry before it, so a device that pins the anchor needs no trust in the classic signatures of the earlier entries.

- `pasejo org join` and the [browser console](../clients/console/_index.md#sign-in-and-approval) show the anchor's fingerprint to people who join afterwards, and `org join --fingerprint` compares against it. Give them the new fingerprint, which `pasejo server status` prints for the organization on the admin's device after the switch.
- Existing members' devices pin the anchor the first time they fetch a log that holds it and log `Organization <name> now requires hybrid signatures; pinned the entry from which it does.` From then on they refuse a log that does not hold that entry at that position:

  ```text
  The membership log of organization <organization> does not hold the entry pinned when it began requiring hybrid signatures. The server may be showing a different organization; ask an admin before continuing.
  ```

For an organization that has been hybrid since its first entry, the anchor is that first entry and the fingerprint never changes.

## Hybrid checkpoints

pasejo-server signs [audit checkpoints](../self-hosting/audit.md#checkpoints) with a hybrid checkpoint key, Ed25519 and ML-DSA-65, both derived from its [master key](../self-hosting/server.md#master-key). Devices that registered when the server published only the Ed25519 half keep that pin: the server publishes an endorsement of the ML-DSA-65 half, signed by the pinned Ed25519 half, and the CLI and the console check it and pin the ML-DSA-65 half beside the Ed25519 one. A server that later offers a different ML-DSA-65 half, or none, is refused like a changed checkpoint key.

A hybrid checkpoint verifies only under both halves, and clients refuse a classic checkpoint that follows a hybrid one in the same chain. Classic checkpoints written before the server had its ML-DSA-65 key still verify under the Ed25519 half. The CLI verifies checkpoints in `pasejo audit verify` and `pasejo audit account`, and when `pasejo org actions --run` co-signs them. A CLI built before hybrid checkpoints existed checks the Ed25519 signature as a classic one, which a hybrid checkpoint's Ed25519 half does not satisfy, so upgrade the CLI together with the server. The browser console comes from the server itself.
