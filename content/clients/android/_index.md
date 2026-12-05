---
title: "Android app"
description: "Read the stores of a pasejo server and edit store files on Android, with autofill in apps and browsers and saving typed logins."
weight: 1
---

The Android app opens the stores of a [pasejo server](../../self-hosting/server.md)
and the store files of the pasejo CLI. It lists stores and entries, reveals
secrets, shows TOTP codes, and fills logins in apps and browsers through
Android's autofill framework. Logins typed into apps and browsers can be
[saved](autofill.md#saving-logins) into store files and into a server's stores. The
interface is translated into the same eight
languages as the CLI. Everyday tasks, from the first run and the server set-up
to recipients, one-time codes and removing the device, are described under
[Everyday use](everyday-use.md), and filling and saving logins under
[Autofill](autofill.md).

The app needs Android 13 (API 33) or later and a secure lock screen. Its source is
[github.com/metio/pasejo-android](https://github.com/metio/pasejo-android).

## Install

Each release publishes the APK on the
[releases page](https://github.com/metio/pasejo-android/releases) with a
`SHA256SUMS` file signed with cosign keyless and a Sigstore bundle next to it.
Releases carry calendar versions with the time of day, such as
`2026.11.29011503`. The APK is signed by the certificate with SHA-256
`ff117c4cada7bdb1c000989519c95e3e2d0f0611520302495615346052d8a3ed`; compare it
with the output of:

```shell
apksigner verify --print-certs pasejo-<version>.apk
```

## Stores on a server

For a server, the app [signs in](everyday-use.md#sign-in) through the system
browser and enrolls the phone as a device that an admin of the organization
[approves](everyday-use.md#approval-wait). The app
[changes the secrets](#changes-to-a-servers-stores) of a server's stores. It does
not approve other devices; approvers do that with the CLI or the
[console](../console/_index.md).

- Secret values are fetched per reveal, so the server records every read.
- The app verifies every log, index and object against keys pinned on first use,
  the organization fingerprint and the server's checkpoint key, so a server that
  withholds, swaps or rolls back data is detected.
- Offline reads work only in organizations that allow them
  (`pasejo org settings --offline-reads true`). The phone then keeps each value it
  fetched encrypted to its own age key, and reports reads from that copy on the
  next online unlock.

### Changes to a server's stores

The app adds, edits, renames and removes secrets in a server's store, each change
a commit of its own that the server holds once the app shows it. Nothing waits on
the phone to be saved, so the store offers no retry and has no recipients. A
change needs a `writer` or `admin` grant on the store (see
[Roles](../../organizations/members.md#roles)) and a reachable server.

Every change builds on the store's index as the phone last fetched it. When
another device committed since, the change is applied again on the newer index,
at most three times, unless that device changed, created or removed a secret
the change touches. The app reads a secret again before every edit, so an older read cannot
hide a change made in between. When another device changed the secret, nothing is
written: the form shows the secret's current value and says that nothing was
saved, or closes when the secret was removed.

The app does not know the person's grant before the first change. A store shows
as writable until a change is refused for a missing grant; the store then says that the organization grants read access only, and offers no
changes until the next lock. The app refuses changes, and says why, in these
cases as well:

- The stores are open from the offline copy, because the server cannot be
  reached. Changes need the server.
- The store's keys were rotated since the unlock. The app opens the stores again
  and keeps the form; saving again writes the change.
- The phone runs a release older than the organization's
  [`min_client_version`](../../organizations/policies.md#policy-keys).
- The organization's plan refuses the request: its limit is reached, its
  subscription lapsed and its stores can only be read, or it is disabled.
- The store kept changing on other devices while the change was retried, or the
  server refused the change as too large.

Renaming a secret leaves a one-time password of the same name under the old
name, in a server's store as in a store file. Autofill attaches a code only to
the login of the same name, so the rename dialog says that the code no longer
comes with the renamed login.

## Store files

A store file needs no server. Add the phone's age recipient to a store with the
CLI:

```shell
pasejo recipient add --public-key <recipient of the phone> --name '<phone model>'
```

The app then opens the file through the system's file picker and keeps access to
it. The ["This phone" screen](everyday-use.md#this-phone-screen), reached from
the top bar of the stores screen, shows the recipient with a short fingerprint, a
QR code and the command above.

The phone's recipient is post-quantum (`age1pq1…`) on a phone whose keys were
created with their [post-quantum halves](#device-keys), and classic (`age1…`) on
a phone set up before them, including one whose keys
[moved](#move-to-post-quantum-keys) since. age encrypts a file to post-quantum
or to classic recipients, never to both, so the command above works only when
the store's recipients are of the same kind as the phone's. For an `age1pq1…`
phone and a store with classic recipients, the CLI refuses:

```console
Error: Cannot encrypt store

Caused by:
    The post-quantum recipient 'age1pq1…' cannot be combined with the classic recipient 'age1…': whoever breaks the classic recipient's key could decrypt the store. Replace every recipient at once with 'pasejo recipient add --replace ...'.
```

Such a store opens on the phone once it moves to post-quantum recipients. Put
the phone's recipient into the file of post-quantum recipients that replaces
every recipient at once, as
[Move a store to post-quantum recipients](../cli/how-to-move-to-post-quantum.md)
describes, and name it afterwards with the command above, which renames a
recipient the store lists already. A phone with a classic recipient opens only
stores with classic recipients, and the CLI refuses its recipient on a
post-quantum store for the same reason.

In store files the app adds, edits, renames and removes secrets, generates
passwords under the same rules and defaults as `pasejo secret generate`, adds and
removes [recipients](everyday-use.md#recipients), and advances
[HOTP counters](everyday-use.md#one-time-codes). It writes the file back after
each change and merges three ways when the file changed elsewhere; conflicting
entries are named and nothing is written. It also creates new store files with
the phone as the only recipient.

A store file kept in a Git repository syncs over SSH with a deploy key the app
creates for that store. Set-up takes the repository's SSH address, branch and
file path, then the new deploy key, which you add to the repository with write
access, and then the SSH host key, whose SHA256 fingerprint you compare with the
one the Git host publishes. The store file must already exist on the branch.
Pushes that wait for a network, the background sync and changed host keys are
covered under [Git sync](everyday-use.md#git-sync).

### Google Password Manager

The app imports the CSV file that Google Password Manager exports into a store
file, and writes a store file back as a CSV file in Google's format.
[Migrate from Google Password Manager](../../migrations/migrate-from-google-password-manager.md)
describes both, including what the import leaves out.

## Keys and unlocking

- The signing key is a [composite](../../organizations/composite-signatures.md)
  of ML-DSA-87 and ECDSA P-384: pasejo's mobile core takes the P-384 half from
  the phone's key store and the ML-DSA-87 half from a seed the app keeps sealed.
- The age identity is post-quantum, an X-Wing key (ML-KEM-768 plus X25519)
  whose recipient starts with `age1pq1`. Phones set up before it existed
  [move to it](#move-to-post-quantum-keys).
- On phones whose key store supports Curve25519 (KeyMint 2), the X25519 key is
  generated and used inside the trusted execution environment (the hardware
  tier). Other phones seal the age identity under key-store keys (the sealed
  tier). The app refuses keys that the key store keeps in software, and keys
  are never backed up, so a new phone is a new device.
- Store keys stay in memory for five minutes after an unlock, or less when
  managed configuration says so, and are dropped when the screen turns off.
- Screens are excluded from screenshots and the recents list. Copied passwords
  are marked sensitive and cleared after 45 seconds, or sooner under
  [managed configuration](#policy-keys).

### Device keys

KeyMint holds no ML-DSA or ML-KEM keys, so the post-quantum halves are sealed
in both tiers: encrypted with AES-256-GCM under a key of the phone's key store,
which the app creates in StrongBox where StrongBox accepts it and in the trusted
execution environment otherwise.

| Key | Hardware tier | Sealed tier |
|---|---|---|
| Ed25519 half of the signing key | Generated and used inside KeyMint. | Sealed under a key-store key. |
| ML-DSA-65 half of the signing key | Sealed under a key-store key of its own. | Sealed under a key-store key of its own. |
| X25519 half of the age identity | Generated and used inside KeyMint; the app receives only the shared secret. It opens for 15 seconds after a biometric or the screen lock. | Part of the X-Wing seed below. |
| ML-KEM-768 half of the age identity | Sealed under a key-store key that opens for the same 15 seconds. | The X-Wing seed, both halves, is sealed under a key-store key that needs a biometric or the screen lock for every use. |

Both halves of the signing key sign without an authentication. On Android 15
and later, the signing key works only while the phone is unlocked.

### Key creation

The app creates the keys the first time it needs them: when you open or create a
store file, set up a store in a git repository, or continue the
[server set-up](everyday-use.md#server-set-up).
The system's prompt "Unlock pasejo" asks once for a biometric or the screen lock,
with the line "Protect this phone's new keys with your screen lock", because the
age identity's seed is sealed under a key that needs an authentication to seal
as well. While it creates them for a store file it opens or creates, the app
shows "Creating this phone's keys…". A phone without a secure lock screen gets no
keys at all.

Every later unlock asks once: the hardware tier's prompt opens the
X25519 key and the ML-KEM seed for 15 seconds, and the sealed tier's prompt
opens the X-Wing seed for that one use.

### Move to post-quantum keys

Phones set up before the post-quantum keys hold an Ed25519 signing key and a
classic X25519 age identity, whose secret the sealed tier seals under an
RSA-3072 key that needs an authentication for every use. Both move in place:

- **Signing key.** When the app starts, it adds the ML-DSA-65 half to a signing
  key without one, with no prompt. The Ed25519 half stays, so the server device
  stays the same device. After each start and unlock, the app records the new
  half with the server: the session takes it, and once the device is active, the
  organization's membership log records it in an entry the hybrid key signs.
  This happens only while the organization does not require hybrid signatures
  yet; see [Setting the phone up again](#setting-the-phone-up-again) for an
  organization that does. A failure leaves the move for the next try.
- **Age identity.** The next unlock in the app moves the identity to an X-Wing
  key. Its prompt says "Open the stores and move this phone to post-quantum
  keys, once". The hardware tier needs no further prompt: the app seals an
  ML-KEM seed within the unlock's 15 seconds, and the X25519 key in KeyMint
  becomes the X-Wing key's classic half. The sealed tier asks once more, with
  the line "Seal this phone's new post-quantum keys with your screen lock",
  seals the new X-Wing seed and the old X25519 secret together under an
  AES-256-GCM key that needs an authentication for every use, and then deletes
  the RSA-3072 key. When the move fails, for example because you cancel the
  second prompt, the keys stay classic, the stores open as before, and the next
  unlock tries again. Unlocks from the fill and save screens never move the
  keys, so autofill asks for no extra authentication.

The classic X25519 identity stays as the phone's previous identity after the
move. The server device keeps the classic recipient it was enrolled with, and
store files stay encrypted to the classic recipient: the app opens store files
with the previous identity, and the ["This phone" screen](everyday-use.md#this-phone-screen)
keeps showing the classic recipient. A server's stores keep opening with the
previous identity, since their keys are wrapped to the classic recipient. The
move alone therefore changes nothing a server or another device
sees, and an organization that
[requires post-quantum wrappings](../../organizations/post-quantum.md#requiring-post-quantum-wrappings)
still hands the phone no store keys. Setting the phone up again gives it a
post-quantum device.

### Setting the phone up again

A server set-up after [Forget server](everyday-use.md#forget-server) always
enrolls a post-quantum device:

- Keys that are still classic move first. The hardware tier asks once. The
  sealed tier asks once when the phone holds no store file, and drops the X25519
  identity; with store files it asks twice, once to open the X25519 secret,
  which stays for the store files, and once to seal the new key.
- A device of yours that holds the phone's signing key and recipient is taken
  over, so no admin approves it again. After a move at unlock, and when the
  organization requires hybrid signatures, the app creates a new signing key
  first, because the earlier device holds the classic recipient or lacks the
  ML-DSA-65 half. The set-up then enrolls a new device that an admin approves,
  and the earlier device stays in the organization until an admin revokes it.

An organization that requires hybrid signatures (`pasejo org require-hybrid`)
no longer accepts a phone whose device was enrolled with an Ed25519 key alone.
The phone then says "This organization requires post-quantum signatures, and
this phone was set up before it had them. Set it up again: an admin approves the
new device and removes the old one." The "Locked" screen offers **Set up again**,
and the stores screen shows the message with **Forget server**; both forget the
server device and open the server set-up. Store files keep opening meanwhile.

### Attestation

The hardware tier attaches the Android Key Attestation chains of its two KeyMint
keys when it enrolls: the Ed25519 half of the signing key and the X25519 key.
The post-quantum halves are sealed, so no attestation covers them, and the
sealed tier carries no attestation at all. The server compares the attested
X25519 key with the device's recipient, and an `age1pq1…` recipient names no
X25519 key it compares. A device enrolled with post-quantum keys therefore does
not meet [`attestation_required`](../../organizations/devices.md#hardware-attestation),
while a moved phone whose device kept its classic recipient still does.

## Managed configuration

A device policy controller configures the app through Android's managed
configuration. The app reads the keys when it starts and again whenever they
change while it runs. A key left unset leaves the choice to the person, or to
the organization's policy. A value of the wrong type is ignored, and so is a
number of seconds of zero or less.

### Set-up keys

| Key | Type | Effect |
|---|---|---|
| `server_url` | string | The `https` URL of the pasejo server. While the phone has neither a server nor a store file, the app opens on the set-up screen instead of the welcome screen. |
| `organization` | string | The identifier of the organization the phone joins. |
| `genesis_hash` | string | The organization fingerprint, pinned when the phone joins. |
| `checkpoint_key` | string | The server's checkpoint key, pinned when the phone joins: the unpadded base64url of its [composite public key](../../organizations/composite-signatures.md#checkpoint-key), as the `key` of `checkpoint_key` in a CLI configuration holds it. |

Each key that is set fills the matching field of the set-up screen, marks it as
set by your organization and locks it. Surrounding spaces are removed, and an
empty value counts as unset.

### Policy keys

The other keys restrict the app. Where a key shares its meaning with an
[organization policy](../../organizations/policies.md#policy-keys), the app also
passes it to the organization's policy as the phone's
[device layer](../../organizations/policies.md#policy-layers), so the strictest of
the organization's value, the server operator's and the phone's is in force for
a server's stores. The device layer stays on the phone: the server neither
receives nor enforces it. A value the organization's policy would not accept is
left out of the layer, which keeps the organization's value in force.

| Key | Type | Default | Effect |
|---|---|---|---|
| `max_unlock_seconds` | integer | unset | The longest the stores stay open after an unlock, store files included. The person chooses among 1, 5, 15 and 60 minutes, 5 by default; the app offers only the choices up to this value, or this value alone when it is below them, and never less than 10 seconds. Tightens the organization's `unlock_max_seconds`. |
| `allow_copy` | bool | `true` | When `false`, the app copies no password or code to the clipboard, from a store file or a server's store, and refuses to edit secrets, because the edit field lets its value be copied. Tightens the organization's `clipboard_allowed`. |
| `clipboard_clear_seconds` | integer | unset | Clears a copied value after this many seconds instead of the 45 seconds the app uses otherwise. A value below 5 counts as 5, and a value above 45 keeps the 45 seconds. Tightens the organization's `clipboard_clear_seconds`. |
| `export_allowed` | bool | `true` | When `false`, the app refuses to export store files for Google Password Manager and says that the phone's management forbids exports. Tightens the organization's `export_allowed`. The app exports no value of a server's stores. |
| `offline_reads` | bool | `true` | When `false`, the phone adds no value to its offline copy of a server's stores, does not open the copy it holds, and deletes it the next time it reaches the server. `true` allows the copy only where the organization's `offline_reads` setting allows it. |
| `key_protection` | choice: `any`, `verified`, `hardware` | `any` | The least protection the phone's device keys need before the app releases a value of a server's stores. Sealed keys meet `verified`, hardware-backed keys meet `hardware`; see [Key protection](../../organizations/policies.md#key-protection). Tightens the organization's `key_protection`. |
| `min_client_version` | string, a release such as `2026.12.7` | unset | The oldest release that may release values of a server's stores. Tightens the organization's `min_client_version`. |

The keys `offline_reads`, `key_protection` and `min_client_version` govern a
server's stores only. A store file belongs to no organization, so the app applies
`max_unlock_seconds`, `allow_copy`, `clipboard_clear_seconds` and
`export_allowed` to it directly and ignores the rest. While the phone is signed
in to an organization, that organization's `file_stores_allowed` and
`export_allowed` hold for store files as well; see
[Store files locked by policy](everyday-use.md#store-files-locked-by-policy).

The app compares `min_client_version` with the version of the pasejo core it is
built with, not with its own release number. A release sets the core's version
to the day of the release, `YYYY.M.D`. A build from source that skips this
step reports `1.0.0`, older than every release, so any `min_client_version`,
from managed configuration or from the organization, makes that build refuse
every value of the organization's stores and show that the organization
requires a newer release.
