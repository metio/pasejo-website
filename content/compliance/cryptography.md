---
title: "Cryptography"
description: "The algorithms pasejo uses for file stores, remote stores, signatures and the audit trail, and how they relate to approved-algorithm lists such as FIPS 140-3."
weight: 9
---

pasejo encrypts every secret value, every secret name and every store name on the client before anything leaves the device, and the keys that decrypt values exist only on the devices, people and recovery recipient entitled to them. Organisations whose cryptography policy prescribes a list of approved algorithms or validated modules need to check the algorithms below against it: pasejo uses algorithms that some of those lists do not include, and its cryptographic implementations have not been validated or evaluated under any scheme.

## Algorithms

- **File stores:** The [age](https://age-encryption.org/) format: hybrid ML-KEM-768 + X25519 recipients (`age1pq1…`), tagged ML-KEM-768 + P-256 recipients of hardware tokens (`age1tagpq1…`), X25519 or SSH recipients, or age plugin recipients such as age-plugin-yubikey, with ChaCha20-Poly1305 for the payload. A file is encrypted to post-quantum or to classic recipients, never to both; see [Move a store to post-quantum recipients](../clients/cli/how-to-move-to-post-quantum.md). Passphrase-protected age identities use scrypt.
- **Secret objects, the index and the lookup object of a remote store:** AES-256-GCM with random 96-bit nonces, under keys derived with HKDF-SHA256 from the store's epoch keys
- **Delivering a store's epoch keys to a CLI, Android or bridge device:** age, to the device's agreement key
- **Delivering a store's names key to a browser console:** HPKE (RFC 9180) with X-Wing (ML-KEM-768 + X25519), HKDF-SHA256 and AES-256-GCM. An organization can [require post-quantum wrappings](../organizations/post-quantum.md) for every device.
- **Membership log entries, store indexes, request proofs, sign-in claims, audit checkpoints, audit tree heads and organization archives:** the composite `id-MLDSA87-ECDSA-P384-SHA512` of RFC 10073, ML-DSA-87 (FIPS 204) together with ECDSA P-384 over SHA-384, both over a message representative holding the SHA-512 of the signed data; a signature verifies only when both halves do, and no other signing algorithm is accepted. See [Composite signatures](../organizations/composite-signatures.md).
- **Audit event chain:** SHA-256 hash chain
- **Audit webhook:** HMAC-SHA256 over the timestamp and body
- **Break-glass account:** Argon2id password hash and a TOTP second factor

Every store has key epochs: when somebody loses access, a store admin rotates to a new epoch whose keys the removed devices never receive, so names and values written afterwards stay hidden from them. Values already read remain known to the person who read them, so the credentials themselves have to be changed at their source; see [Remote stores](../commands/pasejo-cmd-store.md#remote-stores).

## Approved-algorithm lists

pasejo has not been submitted to any certification or evaluation scheme for cryptography, and its client-side encryption does not run in a FIPS 140-3 validated cryptographic module. ChaCha20-Poly1305 and scrypt, which file stores and passphrase-protected identities use, are not FIPS-approved algorithms, and the age wrappings of remote-store keys use ChaCha20-Poly1305 as well. US federal systems, and other systems whose policy requires FIPS-validated cryptography, therefore cannot count pasejo's encryption towards that requirement.

Schemes such as the EU's EUCC and the BSI technical guideline TR-02102 publish their own lists of agreed or recommended mechanisms. Compare the algorithms above with the version of the list your organisation is bound to, and record the outcome in your cryptography policy or risk assessment.

## Key custody

The server never holds a key that decrypts a value or a name. It stores wrappings, which only the receiving device can open, and its own [master key](../self-hosting/server.md#master-key) derives only the checkpoint signing key and the key that protects the break-glass account's TOTP secret. pasejo never sends a device's private keys anywhere; see [Device keys](../organizations/devices.md#device-keys) for where each client keeps them. An organization that sets a [recovery recipient](../commands/pasejo-cmd-org.md#recovery) holds a key that opens every store, and the protection of its identity is the organization's responsibility.
