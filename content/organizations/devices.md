---
title: "Devices"
description: "Device keys, fingerprints, key protection levels and hardware attestation of the devices in an organization."
weight: 3
---

Every device in an organization holds two keys: a signing key that authenticates it to the server and signs its entries in the membership log, and an agreement key that store keys are wrapped to. Admins decide which devices receive store keys by approving and revoking devices, and can require that the keys are protected by a passphrase or secure hardware and that the hardware proves it with an attestation. Approvers may approve devices as well, and members their own; see [Members and roles](members.md#roles).

## Device keys

| Client | Signing key | Agreement key |
|---|---|---|
| CLI | composite ML-DSA-87 and ECDSA P-384, in a file of mode `0600` in the data directory | the age recipient given to `server login --recipient`, or derived from the first global identity: post-quantum (`age1pq1…`, `age1tagpq1…`), X25519, SSH or an age plugin such as age-plugin-yubikey, where a classic one (X25519, SSH, `age1yubikey1…` or another age plugin's recipient) is accepted only with [`--allow-classic`](post-quantum.md); [`server keys`](post-quantum.md#changing-a-devices-key) changes it |
| Android app, hardware tier | composite ML-DSA-87 and ECDSA P-384: the P-384 half in KeyMint's trusted execution environment, the ML-DSA-87 half a seed sealed under a key of the phone's key store | X-Wing (ML-KEM-768 + X25519), recipient `age1pq1…`: the X25519 half generated in the trusted execution environment, where the app receives only the shared secret, and the ML-KEM-768 half sealed under a key that opens for 15 seconds after an authentication |
| Android app, sealed tier | composite ML-DSA-87 and ECDSA P-384: both halves sealed under keys of the phone's key store | X-Wing, recipient `age1pq1…`, sealed under a key of the phone's secure hardware that needs an authentication for every use |
| Browser console | composite ML-DSA-87 and ECDSA P-384: P-384 as a non-extractable WebCrypto key, ML-DSA-87 as a seed sealed by one | an X-Wing key (ML-KEM-768 + X25519) for HPKE, which only ever receives names-only wrappings |

A browser device never receives the key that decrypts secret values; it can read store and secret names for administration, as [Names-only devices](../self-hosting/audit.md#names-only-devices) and the [browser console](../clients/console/_index.md#browser-keys) describe. The Android app chooses its tier when it enrolls: the hardware tier where the phone's key store generates Curve25519 keys in its trusted execution environment, the sealed tier on every other phone. Keys never leave the device, so a new computer or phone is a new device that needs approval again; see [Android app](../clients/android/_index.md). Every signing key is a composite of ML-DSA-87 and ECDSA P-384; [Composite signatures](composite-signatures.md) gives the sizes and what each key signs. A phone set up before the post-quantum age identity changes its device's key to the X-Wing identity at its next unlock in the app; see [Move to post-quantum keys](../clients/android/_index.md#move-to-post-quantum-keys).

## Fingerprints and approval

A device's fingerprint is the first 20 bytes of the SHA-256 of its key type, agreement key, signing algorithm and signing key, both halves of the composite included, printed as five groups of eight hexadecimal characters. `pasejo server login` prints it, `pasejo org devices` lists it for every active device and pending enrollment, and `pasejo org approve DEVICE --fingerprint F` admits a pending device only when its fingerprint is `F`. Compare the fingerprint the device's owner reads from their own screen over a channel other than the server: a server or identity provider under an attacker's control can enroll a device of its own, and the comparison is what catches it.

Every client shows its own fingerprint while it waits: the Android app on its [approval wait](../clients/android/everyday-use.md#approval-wait) screen and the browser console on its "Waiting for approval" screen, each together with the `pasejo org approve` command an approver runs for it. Two clients approve:

- The command line, with `pasejo org approve DEVICE --fingerprint F`.
- The [browser console](../clients/console/everyday-use.md#pending-actions): on the Pending actions tab, type the fingerprint into "Fingerprint shown on the device" beside the device's approval and choose **Approve**. The console computes the fingerprint from the device's record and refuses to sign when the typed one differs.

The Android app does not approve devices, its own included.

### Store keys of an approved device

An approved device reads a store once a device that holds the store's keys has wrapped them for it. `pasejo org approve` does that right after it records the approval, for every store on which the approver holds a role, and prints each wrap as `org actions --run` does:

```text
done: give 1 devices the keys of store <store identifier>
```

It reads the approver's identities, which may ask for a passphrase or a touch, only when such a store exists. The keys of every other store reach the device when a device that holds them runs `pasejo org actions --run`, where each store lists a "give devices the keys" action. An admin sees those actions for every store, so after an approval that leaves any of them, because the admin holds no role on a store or a wrap failed, `org approve` warns:

```text
2 stores have not handed <device identifier> their keys yet; run 'pasejo org actions --run' on a device that holds them.
```

An approver who is not an admin sees only the actions of the stores on which they hold a role, so the warning leaves out stores they hold no role on. An approval that waits for a second admin hands over no keys, because the device becomes active only once the second admin co-signs; its keys then arrive through `org actions --run`. The [browser console](../clients/console/everyday-use.md#pending-actions) holds no store keys and never wraps them, and says so after an approval.

With `pasejo org settings --device-approval automatic`, or automatic device approval chosen on the console's [Settings tab](../clients/console/everyday-use.md#settings), `org actions --run`, or **Run** on the browser console's Pending actions tab, adds devices without anyone comparing fingerprints; [Auto-join](members.md#auto-join) describes what that admits. The policy [`approval_compare`](policies.md#policy-keys) makes approvers compare the fingerprint under manual approval.

`pasejo org revoke DEVICE` removes a device. The server ends the device's sessions, `pasejo org actions` lists a rotation of the keys of every store the device held, and a revoked device never returns: enrolling again creates a new device. Only the command line revokes devices. The Android app's **Remove this device** deletes the device keys and the sign-in on the phone, and the device stays in the membership log until an admin revokes it.

## Revoked device keys

A signing key belongs to the first device that held it. The server refuses to enroll a signing key that any device of the organization holds or held, revoked devices included, and answers with a `409` conflict:

```text
this signing key belonged to a revoked device; create new device keys
```

The keys of a revoked device therefore never enroll again, under any device identifier, and the installation needs new device keys first. The Android app gets them through [Remove this device](../clients/android/_index.md#keys-of-a-revoked-phone), the CLI through `server logout --forget` and a new `server login`:

```sh
pasejo server logout https://pasejo.example.com --forget
pasejo server login https://pasejo.example.com
pasejo org join https://pasejo.example.com <organization identifier> --fingerprint "<organization fingerprint>"
```

`server login` on a server that is still registered signs in with the device identifier and signing key the installation already has. After `--forget` it creates a new device identifier and signing key, and `org join` enrolls a new device that an admin approves. Run `org join` for every organization of that server, since `--forget` removes their registrations as well, and compare the organization's fingerprint again.

## Sign-out and forgotten servers

| Command | Removes | Keeps |
|---|---|---|
| `pasejo server logout [URL]` | the session, on the server and in the data directory | the server registration, the device identifier and signing key, the registered organizations and their verified logs; the next `server login` signs in as the same device |
| `pasejo server logout [URL] --forget` | the session, the server registration with its pinned checkpoint key and registered organizations, and the device's directory in the data directory: signing key, verified logs, audit positions and the caches of the server's stores | the device in each organization, which stays active until an admin runs `pasejo org revoke`; the store registrations of the server's stores |
| `pasejo store remove NAME` | the store registration; with `--remove-data` also the store's cache directory | the server registration, the device and its session |

None of them changes the organization's membership log. A device left behind by `--forget` keeps its access to the stores it holds keys for until it is revoked, so revoke it once its replacement is approved. The store registrations of a forgotten server open again once the installation has joined the organization again and its new device holds the store keys.

## Key protection levels

The [policy](policies.md) `key_protection` sets the protection every person's device needs before it reads secret values:

| Level | Devices that meet it |
|---|---|
| `any` (default) | every device |
| `verified` | identities protected by a passphrase, the Android sealed tier, and everything `hardware` admits |
| `hardware` | identities kept in secure hardware: age plugin identities such as age-plugin-yubikey, and the Android hardware tier |

Browser devices meet every level because they never receive a data key, and devices of machine users are exempt. Set the level with `pasejo org policy set key_protection=verified`, or for every organization on a server with `key_protection` in the server's [`[policy]` table](../self-hosting/server.md#configuration); the stricter of the two applies.

The level takes effect in three places:

- The server refuses to enroll or add a device whose declared protection falls short.
- Devices enrolled before the level tightened receive no keys of new store epochs. The server lists them under `pasejo org actions` for replacement and rotates the keys of every store they hold, so the next `org actions --run` cuts them off from later changes. A device to replace stays listed until an admin revokes it; its owner then joins again from a device that meets the level.
- The CLI refuses to reveal a value when the identities of the store fall short, judged from the weakest of the global and per-store identities.

## Declared protection

Each device declares how it protects its keys when `org create` or `org join` enrolls it:

| Declaration | Declared by |
|---|---|
| `hardware` | the CLI when every global identity is an age plugin identity; the Android hardware tier |
| `passphrase` | the CLI when its weakest global identity is passphrase-protected |
| `sealed` | the Android sealed tier |
| `file` | the CLI with an unprotected identity file or without a global identity; any device enrolled by a release that predates protection levels |
| `browser` | the browser console |
| `machine` | devices of machine users; the server refuses this declaration for a person's device |
| `paper` | an admin's [paper device](paper-devices.md), whose keys are printed and which meets no level above `any` |

The CLI declares the weakest of its global identities, since any of them opens the store keys. The declaration is a claim the server cannot check. An organization that needs proof requires an attestation.

## Hardware attestation

The [server-enforced policy](policies.md#policies-the-server-enforces) `attestation_required` asks for proof that a person's device keys were generated in secure hardware:

| Value | A person's device enrolls only with |
|---|---|
| `none` (default) | nothing |
| `hardware` | an attestation that places its keys in a trusted execution environment or a secure element |
| `verified_boot` | a `hardware` attestation from a phone whose locked bootloader verified the operating system with the manufacturer's key, or with a key listed in `attestation_boot_keys` |

Set it with `--server`, because the server enforces it:

```sh
pasejo org policy set --server attestation_required=hardware
```

The operator can set `attestation_required`, `attestation_boot_keys` and `attestation_max_age_seconds` for every organization in the server's `[policy]` table. The stricter level of the two layers applies, and boot keys listed in either layer are accepted.

The server checks the attestation when a device enrolls and again when its addition to the log arrives. Approving clients check it before signing that addition: `pasejo org approve` refuses a device that falls short, `org actions --run` skips it in automatic approval, and the [browser console](../clients/console/everyday-use.md#pending-actions) warns not to approve it. These clients check against the organization's own setting. The server and every client verify chains against anchors bundled with the release: Google's Android Key Attestation roots and revocation list, and Yubico's PIV attestation anchors, all as fetched on 2026-11-29. The anchors and the revocation list age with the binary. A device of a machine user is exempt.

Devices that joined before the organization set `attestation_required` keep their access; replace them through `attestation_max_age_seconds` or revoke them.

### Android Key Attestation

The Android app's hardware tier attaches the Android Key Attestation chains of its two keys in the phone's key store when it enrolls: the P-384 half of the signing key and the X25519 key. The ML-DSA-87 and ML-KEM-768 halves are sealed, so no attestation covers them. The sealed tier carries no attestation and cannot meet `hardware`. The server checks that the chains end in a Google root, that no certificate is revoked, that the attested keys are the device's own, the signing key by its P-384 half, and that both keys report a trusted execution environment or StrongBox. The agreement key counts as the device's own when it is the X25519 key of the device's recipient; an `age1pq1…` recipient names no such key, so a phone's device, whose recipient is `age1pq1…`, does not meet `hardware` or `verified_boot`.

Under `verified_boot`, the attestation also has to report a locked bootloader. A phone that boots an operating system signed with its owner's key, such as GrapheneOS, reports a self-signed boot; accept it by listing the SHA-256 of that operating system's verified boot key in lowercase hexadecimal (1 to 32 keys):

```sh
pasejo org policy set --server 'attestation_boot_keys=["<64 hex digits>"]'
```

### YubiKey PIV attestation

A CLI whose recipient is an age-plugin-yubikey identity meets `hardware` with the YubiKey's PIV attestation of the slot that holds the identity. Its signing key lives in a file, so the attestation covers the agreement key that opens store keys. A YubiKey reports no boot state, so `verified_boot` admits only phones. Other CLI devices and browser devices cannot attest.

Record the attestation with [ykman](https://developers.yubico.com/yubikey-manager/) and pass it to `server login`. The file holds the slot's attestation certificate followed by the YubiKey's own attestation certificate from slot `f9`; for the identity in retired slot 1 (`82`):

```sh
ykman piv keys attest 82 slot.pem
ykman piv certificates export f9 f9.pem
cat slot.pem f9.pem > attestation.pem
pasejo server login https://pasejo.example.com --recipient age1yubikey1... --attestation attestation.pem --allow-classic
```

An `age1yubikey1…` recipient is classic, so `server login` accepts it only with `--allow-classic`.

pasejo checks the chain against Yubico's PIV anchors and refuses a file that attests another key than the recipient. The attestation is kept with the server registration and goes with every later `org create` and `org join`. A pasejo built with the `yubikey` feature records the same chain directly with `--attestation-from-yubikey`, which needs `pcscd` running; the release archives are built without that feature. See [YubiKeys](../clients/cli/how-to-use-yubikeys.md) for creating the identity.

## Attestation age and device replacement

An attestation describes the keys and the boot at the moment the keys were generated, and neither Android nor a YubiKey attests an existing key afresh. A device renews its attestation by being replaced. The server-enforced policy `attestation_max_age_seconds`, from 3600 (an hour) to 31536000 (a year), lists every active device of a person that was added longer ago under `pasejo org actions` for replacement:

```sh
pasejo org policy set --server attestation_max_age_seconds=15552000
```

When the operator sets the key too, the shorter age applies. The listing does not remove anything: the device keeps working until an admin runs `pasejo org revoke DEVICE`, and its owner then enrolls a new device, which needs approval and, under `attestation_required`, a fresh attestation.
