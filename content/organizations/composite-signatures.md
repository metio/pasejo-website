---
title: "Composite signatures"
description: "How devices and the server sign with RFC 10073 id-MLDSA87-ECDSA-P384-SHA512 composites, the sizes of keys and signatures, and where each client keeps both halves."
weight: 6
aliases:
  - /organizations/hybrid-signatures/
---

Every signature in pasejo's server protocol is a composite of ML-DSA-87 and ECDSA P-384, the algorithm `id-MLDSA87-ECDSA-P384-SHA512` of [RFC 10073](https://www.rfc-editor.org/rfc/rfc10073). A signature verifies only when both halves verify, so forging one takes breaking the post-quantum ML-DSA-87 and the classic ECDSA P-384 together. Clients and the server accept no other signing algorithm: a device, a checkpoint pin or a membership log signed with another key does not verify.

## What is signed

| Signed object | Signed by |
|---|---|
| Membership log entries and proposals | the device that appends them, and a second admin's device when two-admin approval is on |
| Store indexes | the device that commits a change |
| [Request proofs](../self-hosting/audit.md#request-proofs) | the device the session belongs to, on every authenticated API request |
| Session claims at sign-in | the device that signs in |
| [Audit checkpoints](../self-hosting/audit.md#checkpoints) | the server's checkpoint key, and the co-signing devices of members |
| [Audit tree heads](../self-hosting/audit.md#audit-tree) | the server's checkpoint key |
| Organization archives of `pasejo org export` | the server's checkpoint key |

Each kind of object has its own application context, `pasejo:` followed by a label such as `log-entry/v1`, `index/v1`, `request/v1`, `token/v1`, `checkpoint/v1`, `tree-head/v1` or `export/v1`, so a signature over one kind of object never verifies as a signature over another.

## Construction and sizes

Both halves sign the same message representative of RFC 10073: a fixed prefix, the label `COMPSIG-MLDSA87-ECDSA-P384-SHA512`, the application context and the SHA-512 of the signed payload. ML-DSA-87 signs it with the label as its FIPS 204 context, ECDSA P-384 with SHA-384. Signers produce ECDSA signatures with a low `s`; verifiers require exact DER and accept a high `s`, as the RFC's own test vector carries one.

| Value | Bytes | Unpadded base64url |
|---|---|---|
| Public key: the ML-DSA-87 key (2592 bytes) followed by the uncompressed P-384 point (97 bytes) | 2689 | 3586 characters |
| Signature: the ML-DSA-87 signature (4627 bytes) followed by the DER ECDSA signature (8 to 104 bytes) | at most 4731 | at most 6308 characters |

Public keys travel tagged with their algorithm, as `{"algorithm":"mldsa87-p384","key":"<base64url>"}`, in log entries, in `GET /v1/server` and in the `checkpoint_key` of a CLI configuration. The CLI's `signing.key`, the private keys on a [paper device](paper-devices.md) and the bridge's device file hold a private key as one line, `v1:mldsa87-p384:<base64url>`, the 32-byte ML-DSA-87 seed followed by the 48-byte P-384 scalar.

## Where the halves live

| Client | ECDSA P-384 half | ML-DSA-87 half |
|---|---|---|
| CLI | in `signing.key`, a file of mode `0600` in the data directory | in the same file, as a seed |
| Browser console | a non-extractable WebCrypto key in IndexedDB | a seed sealed by a non-extractable AES-GCM key, opened only while one signature is made |
| Android app | hardware tier: a key in KeyMint's trusted execution environment, never in StrongBox, which pasejo's mobile core reaches through the app; sealed tier: a scalar sealed under a key of the phone's key store | a seed sealed under a key of the phone's key store, which the app hands to the core |
| Kubernetes bridge | in the device file of `pasejo-bridge keygen`, mode `0600` | in the same file, as a seed |
| Paper device | printed on the sheet | printed on the sheet, as a seed |
| pasejo-server | derived from its [master key](../self-hosting/server.md#master-key) | derived from its master key |

The mobile core checks every ECDSA signature the phone's key store returns against the device's public key before it uses it, so a key store that signs with another key fails on the phone and not at the server. When an Android attestation covers the signing key, it has to attest the key's P-384 half; see [Android Key Attestation](devices.md#android-key-attestation). A CLI whose recipient is an age-plugin-yubikey identity keeps its signing key in the file all the same; the YubiKey holds the agreement key.

## Checkpoint key

pasejo-server derives its checkpoint key from the master key with HKDF-SHA256, one label for each half. `GET /v1/server` publishes the public key as `checkpoint_key`. `pasejo server login` pins it when a device first registers, the browser console pins it on its first visit and the Android app when the phone joins, and each refuses a server that later presents a different key. `pasejo org export` prints the pinned key in unpadded base64url, which is the form `pasejo-server import --source-key` takes; see [Organization import](../self-hosting/server.md#organization-import).

## Keys in another form

The CLI refuses a `signing.key` that does not hold a composite key and a checkpoint pin that is not one, and names the remedy:

```text
The device's signing key at <path> is not a composite ML-DSA-87 and ECDSA P-384 key, which this pasejo requires. Register the device again: run 'pasejo server logout --forget' and then 'pasejo server login'.
```

```text
The checkpoint key pinned for <url> is not a composite ML-DSA-87 and ECDSA P-384 key, which this pasejo requires. Register the device again: run 'pasejo server logout --forget <url>' and then 'pasejo server login <url>'.
```

`pasejo server logout --forget` removes the server's registration and the device's keys even when they cannot be read. The new device gets a new fingerprint and joins each organization again with `pasejo org join`, where it waits for [approval](devices.md#fingerprints-and-approval). The browser console replaces a stored device without a composite key by a new one, and the bridge refuses a device file without one; [Upgrading](../self-hosting/upgrading.md#20261210) lists what to do for each.
