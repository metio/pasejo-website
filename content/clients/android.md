---
title: "Android app"
description: "Read the stores of a pasejo server and edit store files on Android, with autofill in apps and browsers."
weight: 2
---

The Android app opens the stores of a [pasejo server](../self-hosting/server.md)
and the store files of the pasejo CLI. It lists stores and entries, reveals
secrets, shows TOTP codes, and fills logins in apps and browsers through
Android's autofill framework. The interface is translated into the same eight
languages as the CLI.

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

For a server, the app signs in through the system browser and enrolls the phone
as a device that an admin of the organization
[approves](../organizations/devices.md#fingerprints-and-approval). A server's stores are
read-only on the phone, and approving devices from the phone is not implemented
yet.

- Secret values are fetched per reveal, so the server records every read.
- The app verifies every log, index and object against keys pinned on first use,
  the organization fingerprint and the server's checkpoint key, so a server that
  withholds, swaps or rolls back data is detected.
- Offline reads work only in organizations that allow them
  (`pasejo org settings --offline-reads true`). The phone then keeps each value it
  fetched encrypted to its own age key, and reports reads from that copy on the
  next online unlock.

## Store files

A store file needs no server. Add the phone's age recipient to a store with the
CLI:

```shell
pasejo recipient add --public-key <recipient of the phone>
```

The app then opens the file through the system's file picker and keeps access to
it. The "This phone" screen, reached from the top bar of the stores screen, shows
the recipient with a short fingerprint, a QR code and the command above.

In store files the app adds, edits, renames and removes secrets, generates
passwords under the same rules and defaults as `pasejo secret generate`, adds and
removes recipients, and advances HOTP counters. It writes the file back after
each change and merges three ways when the file changed elsewhere; conflicting
entries are named and nothing is written. It also creates new store files with
the phone as the only recipient.

A store file kept in a Git repository syncs over SSH with a deploy key the app
creates for that store. Set-up takes the repository's SSH address, branch and
file path, then the new deploy key, which you add to the repository with write
access, and then the SSH host key, whose SHA256 fingerprint you compare with the
one the Git host publishes. The store file must already exist on the branch.

## Keys and unlocking

- On phones whose key store supports Curve25519 (KeyMint 2), the signing key
  (Ed25519) and the age identity (X25519) are generated and used inside the
  trusted execution environment. Other phones seal both under key-store keys, the
  age identity under one that needs a biometric or the screen lock for every use.
  The app refuses to enroll when the key store keeps any of these keys in
  software, and keys are never backed up.
- Store keys stay in memory for five minutes after an unlock, or less when
  managed configuration says so, and are dropped when the screen turns off.
- Screens are excluded from screenshots and the recents list. Copied passwords
  are marked sensitive and cleared after 45 seconds.

## Autofill

- The app trusts a web domain only when a browser from Google's list of
  privileged browsers reports it, matched by package name and signing
  certificate.
- An app receives the credentials of a domain whose
  `/.well-known/assetlinks.json` names it, and entries whose `url` names
  `androidapp://<package>` together with an `android-cert` field holding the
  app's certificate fingerprint.
- The chosen credential is released only when it still matches.

## Managed configuration

A device policy controller can set `server_url`, `organization`,
`genesis_hash`, `checkpoint_key`, `max_unlock_seconds` and `allow_copy`. Set
values lock the matching fields of the set-up screen.
