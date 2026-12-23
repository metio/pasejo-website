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
QR code and the command above. Take the recipient it shows now, since a
[replacement of the store-file key](#store-file-key) changes it.

The phone's recipient is post-quantum (`age1pq1…`). A phone set up before
post-quantum keys shows its classic recipient (`age1…`) until its next unlock in
the app [moves](#move-to-post-quantum-keys) its keys. age encrypts a file to
post-quantum or to classic recipients, never to both, so the command above works
only when the store's recipients are post-quantum as well. For a store with
classic recipients, the CLI refuses:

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
recipient the store lists already.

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

- The signing key is an RFC 10073 `id-MLDSA87-ECDSA-P384-SHA512`
  [composite](../../organizations/composite-signatures.md) of ML-DSA-87 and
  ECDSA P-384. Signing needs no authentication.
- The age identity is post-quantum, an X-Wing key (ML-KEM-768 plus X25519)
  whose recipient starts with `age1pq1`. Phones set up before it existed
  [move to it](#move-to-post-quantum-keys).
- On phones whose key store supports Curve25519 (KeyMint 2), the P-384 key and
  the X25519 key are generated and used inside the trusted execution
  environment (the hardware tier). Other phones seal both keys under key-store
  keys (the sealed tier). The app refuses keys that the key store keeps in
  software, and keys are never backed up, so a new phone is a new device.
- Store keys stay in memory for five minutes after an unlock, or less when
  managed configuration says so, and are dropped when the screen turns off.
- Screens are excluded from screenshots and the recents list. Copied passwords
  are marked sensitive and cleared after 45 seconds, or sooner under
  [managed configuration](#policy-keys).

### Device keys

KeyMint holds no ML-DSA or ML-KEM keys, and StrongBox holds no P-384 or
Curve25519 keys. The hardware tier therefore keeps its P-384 and X25519 keys in
KeyMint's trusted execution environment, also on phones with StrongBox. Every
key the app keeps sealed is encrypted with AES-256-GCM under a key of the
phone's key store, which the app creates in StrongBox where StrongBox accepts
it and in the trusted execution environment otherwise.

| Key | Hardware tier | Sealed tier |
|---|---|---|
| P-384 half of the signing key | Generated and used inside KeyMint's trusted execution environment, never in StrongBox; KeyMint signs with SHA-384. | A scalar sealed under a key-store key that needs no authentication. |
| ML-DSA-87 half of the signing key | A seed sealed under a key-store key of its own that needs no authentication. | The same. |
| X25519 half of the age identity | Generated and used inside KeyMint; the app receives only the shared secret. It opens for 15 seconds after a biometric or the screen lock. | Part of the X-Wing seed below. |
| ML-KEM-768 half of the age identity | Sealed under a key-store key that opens for the same 15 seconds. | The X-Wing seed, both halves, is sealed under a key-store key that needs a biometric or the screen lock for every use. |
| X25519 half of the [store-file key](#store-file-key), from its first replacement on | Generated and used inside KeyMint; it opens for the same 15 seconds as the age identity. | Part of the store-file key's X-Wing seed below. |
| ML-KEM-768 half of the store-file key, from its first replacement on | Sealed under a key-store key that opens for the same 15 seconds. | The X-Wing seed, both halves, is sealed under an AES-256-GCM key of its own that needs a biometric or the screen lock for every use, sealing included. |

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

Every later unlock asks once for the age identity: the hardware tier's prompt
opens the X25519 key and the ML-KEM seed for 15 seconds, and the sealed tier's
prompt opens the X-Wing seed for that one use. Once the
[store-file key](#store-file-key) is a key of its own, the sealed tier asks once
more to open it.

### Store-file key

Store files are encrypted to a store-file key, which the app keeps apart from
the age identity so that it can replace it without new device keys. Until the
first replacement finishes, the store-file key is the age identity itself. From
then on it is a key of its own, an X-Wing key with an `age1pq1…` recipient like
the age identity. The ["This phone" screen](everyday-use.md#this-phone-screen)
and "Add a store file" show the store-file key's recipient, and new store files
are encrypted to it. A server device keeps the age identity's recipient, so the
server and its admins see no change when the store-file key is replaced.

The app replaces the store-file key 365 days after the last replacement
finished, or before the first one, 365 days after the phone's keys were created,
and whenever you press [**Replace key**](everyday-use.md#this-phone-screen).
A replacement that is due starts at the next unlock on the app's own screens and
only on post-quantum keys; a phone still on classic keys starts it in the unlock
that [moves](#move-to-post-quantum-keys) them. Unlocks from autofill, the save
screen, passkey requests and the Google Password Manager import and export
never start or advance a replacement.

A replacement goes through every store file the phone lists:

1. A store file that lists the old key gets the new key under the same
   recipient name and is saved.
2. The file as written, read again or fetched again from its branch, must open
   with the new key.
3. Once every store file passed both steps, each drops the old key and is saved
   again.
4. The new key becomes the store-file key, the old one is deleted unless it is
   the age identity, and the 365 days start again.

A store file in a git repository commits and pushes each of these saves like any
other change. A store file that does not open, has changes that are not saved
yet, cannot be written or waits for a push holds the replacement, which goes on
at a later unlock. The app records each step before the next one, so a
replacement that a crash, a cancelled prompt or an unreachable host stopped
resumes where it stopped. A store file that lists neither key, such as one still
on the classic key, is left as it is. With no store file and no server device,
**Replace key** still makes the new key; the replacement finishes at the first
unlock that opens a store.

The phone keeps its name among a store's recipients, and a computer that reads
the store file sees the new key. A recipient copied from the phone before the
replacement is stale: a computer that adds the phone to a store afterwards
needs the new one from "This phone". Only the store files the phone lists move
to the new key. Once an old store-file key is deleted, the phone no longer
opens copies encrypted to that key alone, such as earlier versions in git
history or backups and store files it does not list.

The store-file key changes the prompts of the sealed tier only:

- On the hardware tier, the one authentication of an unlock opens the
  store-file key as well.
- On the sealed tier, every unlock, autofill, saves and passkeys included, asks
  once more, with the line "Open the key of this phone's store files", once the
  store-file key is a key of its own. The unlock that starts a replacement asks
  once more, with the line "Seal this phone's new store-file key with your
  screen lock", and while a replacement is unfinished an unlock asks once more
  for the new key. Cancelling a prompt that opens a key fails the unlock and
  leaves the replacement as it was; cancelling the prompt that seals the new
  key leaves the replacement for the next unlock, and the unlock goes on.

### Installations from before composite signatures

Servers accept no signing key other than the composite one, and the app's
earlier signing keys were Ed25519 keys. On its first start, an installation
with such a key replaces it with a new composite signing key. The age identity,
the store files, the git repositories and their deploy keys stay as they were.
A server set-up is removed once, together with the server's checkpoint key the
set-up remembered, and the dialog "Set up the server again" says so:

> pasejo now signs with post-quantum composite keys (ML-DSA-87 with ECDSA
> P-384), and servers accept no other signing key. This phone's signing key was
> replaced, and its server set-up was removed, since the server cannot take the
> old key. Set up the server again; an admin approves the new device and removes
> the old one. Store files, git repositories and this phone's age key stay as
> they were.

The dialog shows over every screen until you dismiss it or set up a server
again. The [server set-up](everyday-use.md#server-set-up) then enrolls a new
device, which an admin approves; the old device stays in the organization until
an admin revokes it.

### Move to post-quantum keys

Phones set up before the post-quantum age identity hold a classic X25519 age
identity, whose secret the sealed tier seals under an RSA-3072 key that needs an
authentication for every use. The next unlock in the app moves the identity to
an X-Wing key in place. Its prompt says "Open the stores and move this phone to
post-quantum keys, once". The hardware tier needs no further prompt: the app
seals an ML-KEM seed within the unlock's 15 seconds, and the X25519 key in
KeyMint becomes the X-Wing key's classic half. The sealed tier asks once more,
with the line "Seal this phone's new post-quantum keys with your screen lock",
seals the new X-Wing seed and the old X25519 secret together under an
AES-256-GCM key that needs an authentication for every use, and then deletes
the RSA-3072 key. When the move fails, for example because you cancel the
second prompt, the keys stay classic, the stores open as before, and the next
unlock tries again. Unlocks from the fill and save screens never move anything,
so the move adds no prompt to autofill; they open the stores with both
identities.

The classic X25519 identity stays as the phone's previous identity while
something is still encrypted to its recipient, and the same unlock moves the
rest:

- Every store file still encrypted to the classic recipient is written again to
  the X-Wing recipient in one save, since age cannot encrypt a file to both
  kinds. The X-Wing recipient takes the phone's place among the store's
  recipients under the same name; a store that lists it already keeps that
  entry and loses the classic one. When another device changed the file
  meanwhile, the save merges its changes, read with the classic identity, as
  any save does. A store in a git repository is written locally and pushed
  like any other change. A store with changes that are not saved yet, and a
  store whose save fails, stay on the classic recipient and move at a later
  unlock.
- A store that lists other people's classic recipients stays on the classic
  recipient, since a post-quantum recipient cannot share a file with them. The
  stores screen names each such store with those recipients, as in "These
  stores still use this phone's old classic key, because they list other
  classic keys: Team (laptop, Alex). They move once those people have
  post-quantum keys." The store moves once it lists no other classic
  recipient: the next unlock writes it to the X-Wing recipient when the other
  classic recipients were removed, and nothing is left to do when those people
  [moved it to post-quantum recipients](../cli/how-to-move-to-post-quantum.md)
  themselves with the phone's X-Wing recipient among them.
- A server device that still has the classic recipient changes its keys to the
  X-Wing identity. The change needs the server; when it cannot be reached, the
  next unlock tries again. Until an admin's client wraps the stores' keys to
  the new recipient, the app opens the server's stores with both identities,
  and the stores screen says "Some of the server's stores still use this
  phone's old classic key until an admin of the organization opens pasejo,
  which gives them new keys."

Store files the phone creates are always encrypted to the recipient of its
[store-file key](#store-file-key), which is the age identity's `age1pq1…`
recipient once the keys moved and until the first replacement, and a key of its
own afterwards. The ["This phone" screen](everyday-use.md#this-phone-screen)
shows that recipient.

The classic identity goes once nothing needs it: every listed store file opens,
none is still encrypted to the classic recipient, the unlock is a later one than
the unlock that wrote any of them, so the X-Wing identity proved it opens them,
and no store of the server device keeps keys for the classic recipient alone. A
store file that fails to open keeps the classic identity in place. The hardware
tier then drops the classic identity at once, without a prompt. The sealed tier
drops it at the next unlock in the app, which asks once more with the line "Drop
this phone's old classic key, which nothing uses any more" and seals the X-Wing
seed alone. Autofill never moves keys, store files or server devices and never
drops the classic identity.

### Setting the phone up again

A server set-up after [Forget server](everyday-use.md#forget-server) always
enrolls a post-quantum device:

- Keys that are still classic move first. The hardware tier asks once. The
  sealed tier asks once when the phone holds no store file, and drops the X25519
  identity; with store files it asks twice, once to open the X25519 secret,
  which stays for the store files, and once to seal the new key.
- The app keeps the signing key while the device's recipient, the age identity's, is the
  one its last device enrolled with or moved to. A replacement of the
  [store-file key](#store-file-key) does not change it, so it does not make the
  app create a new signing key. An active device of yours that holds the
  phone's signing key and the device's recipient is then taken over, so no admin approves it
  again. When the recipient changed since, as after a move while no server was
  set up, the app creates a new signing key first. The set-up then enrolls a
  new device that an admin approves, and the earlier device stays in the
  organization until an admin revokes it.

### Keys of a revoked phone

A phone whose device an admin revoked keeps its keys, and the server refuses
to enroll a signing key that any device of the organization held. A set-up
after [Forget server](everyday-use.md#forget-server) keeps the signing key
unless the device's recipient changed since its last device enrolled or moved,
so the join after the next sign-in fails with "The server refused: the server
answered 409: this signing key belonged to a revoked device; create new device
keys".

[Remove this device](everyday-use.md#remove-this-device) deletes the keys,
the store-file keys included, and
the next server set-up creates new ones and enrolls a new device that an admin
approves. It also forgets the phone's store files, so add another device as a
[recipient](everyday-use.md#recipients) first to a store file whose only
recipient is the phone. See [Revoked device keys](../../organizations/devices.md#revoked-device-keys)
for the CLI.

### Attestation

The hardware tier attaches the Android Key Attestation chains of its two
key-store keys when it enrolls: the P-384 half of the signing key and the X25519
key. The ML-DSA-87 and ML-KEM-768 halves are sealed, so no attestation covers
them, and the sealed tier carries no attestation at all. The server compares
the attested X25519 key with the device's recipient, and an `age1pq1…`
recipient names no X25519 key it compares. A phone's device has an `age1pq1…`
recipient, so it does not meet
[`attestation_required`](../../organizations/devices.md#hardware-attestation).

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
