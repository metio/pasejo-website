---
title: "Concepts"
description: "Stores, secrets, one-time passwords, recipients and identities, organizations, members, devices and policies, and which clients handle each."
weight: 1
---

Every pasejo client uses the same words for the same things: a secret lives in a
store, a store file is encrypted to recipients and opened with identities, and a
store on a server belongs to an organization whose approved devices read it under
the organization's policies. The four clients are the
[Android app](../clients/android/_index.md), the
[browser extension](../clients/browser-extension/_index.md), the
[browser console](../clients/console/_index.md) and the
[command line](../clients/cli/_index.md); the
[capability table](../clients/_index.md#capabilities) compares them in full.

## Store

A store holds secrets, one-time passwords and passkeys. It comes in two kinds,
and every client except the browser console opens both.

### Store file

A store file is a single file encrypted with [age](https://age-encryption.org/)
to the store's [recipients](#recipient). It needs no server: you keep it
wherever you like, on a disk, on a cloud drive or in a Git repository, and
everybody whose [identity](#identity) matches one of its recipients can open it.
A store file has no sign-in, no per-person access rights and no record of who
read what.

- The [Android app](../clients/android/_index.md#store-files) creates store
  files with the phone as the only recipient, opens existing ones, edits them and
  syncs store files kept in a Git repository over SSH.
- The [command line](../clients/cli/how-to-add-store.md) creates, reads and edits
  store files, and keeps them in sync with
  [Git](../clients/cli/how-to-use-pasejo-with-git.md) or other tools through
  [hooks](../clients/cli/how-to-use-hooks.md).
- The [browser extension](../clients/browser-extension/everyday-use.md) fills
  from the store files the command line on the same computer has registered.

### Store on a server

A store on a [pasejo server](../self-hosting/server.md), also called a remote
store, belongs to an [organization](#organization). Clients encrypt secret
names, store names and values before they reach the server, so the server sees
opaque identifiers only. A remote store has no recipients: access comes from
grants to people and teams, and the store's keys reach their approved
[devices](#device). Clients fetch a value from the server when they read it, and
the server records each read in the organization's
[audit trail](../self-hosting/audit.md). Where an organization allows offline
reads, devices keep an encrypted copy and report the reads from it once they
reach the server again.

- The [Android app](../clients/android/_index.md#stores-on-a-server) reads the
  stores of one server and adds, edits, renames and removes their secrets.
- The [command line](../clients/cli/_index.md) creates remote stores, reads and
  edits their secrets, grants access and
  [moves a store file to a server](../clients/cli/how-to-migrate-store.md).
- The [browser extension](../clients/browser-extension/everyday-use.md#stores-on-a-pasejo-server)
  fills from the remote stores the command line on the same computer holds.
- The [browser console](../clients/console/everyday-use.md#tabs) shows store
  names, grants and entry counts, and never a secret value.

## Secret

A secret is a piece of text stored under a name. Its first line is the password,
and further lines hold fields such as a username or a URL, or free notes:

```text
my-secret-password
username: my-user
url: https://example.com
```

Clients that fill logins read the fields: the `uri`, `url`, `link` and `site`
fields say which sites and apps a login belongs to, and the browser extension
takes the username from a `login`, `email` or `username` field. A secret can
also carry a [fill policy](../clients/browser-extension/everyday-use.md#filling-a-credential)
of its own, such as `pasejo-fill: never`.

- The [Android app](../clients/android/everyday-use.md#secrets-in-store-files)
  reveals and copies secrets, adds, edits, renames and removes them, and
  [fills logins](../clients/android/autofill.md) in apps and browsers.
- The [browser extension](../clients/browser-extension/everyday-use.md#filling-a-credential)
  fills the username and password of a matching secret into a web page. It adds
  no logins.
- The [command line](../clients/cli/how-to-add-secret.md) adds, shows, edits,
  searches, copies and moves secrets, and hands them to other programs.
- The browser console receives the keys for store and secret names, and never a
  value.

## One-time password

A one-time password entry holds the shared key of a two-factor login and
produces short-lived codes from it, either time-based (TOTP) or counter-based
(HOTP). It is an entry of its own next to the secrets of a store, and clients
that fill logins attach its code to the login of the same name.

- The [Android app](../clients/android/everyday-use.md#one-time-codes) shows
  TOTP codes in every store and HOTP codes in store files the phone can write,
  and [autofill](../clients/android/autofill.md#one-time-codes-in-autofill) fills
  them into code fields.
- The [browser extension](../clients/browser-extension/everyday-use.md#one-time-codes)
  fills the TOTP code with the login when a URL field of the secret names the
  page's host. It never hands out HOTP codes.
- The [command line](../clients/cli/how-to-add-otp.md) adds TOTP and HOTP entries
  from a key, an `otpauth://` URL or a QR code, and shows and copies their codes.

## Passkey

A store can keep passkeys next to the logins they belong to.

- The [browser extension](../clients/browser-extension/reference.md#limits) signs
  in with passkeys kept in pasejo stores, and saves the passkeys a website
  registers once passkeys are turned on in its options.
- The [command line](../commands/pasejo-cmd-passkey.md) lists and removes
  passkeys and decides whether a store accepts them.

## Recipient

A recipient is a public key a store file is encrypted to. The recipients are
part of the store file, so everybody who opens it sees them, and every change
to the list encrypts the store again. A recipient is an age key, an SSH key or
a key on a hardware token such as a YubiKey. age's post-quantum keys protect a
store against a future quantum computer; age encrypts a file either to
post-quantum or to classic recipients, never to both. Removing a recipient keeps
later versions of the file from it, while copies and earlier versions, in
backups or Git history, stay readable with its key.

Everybody who reads a store file reads all of it, so secrets meant for a
different group of people go into a store of their own.

- The [Android app](../clients/android/everyday-use.md#recipients) lists, adds
  and removes the recipients of its store files, and shows the phone's own
  recipient on its [This phone screen](../clients/android/everyday-use.md#this-phone-screen).
- The [command line](../clients/cli/how-to-add-recipient.md) adds recipients from
  a key, a file or a Codeberg, GitHub or GitLab account, and removes them.
- Stores on a server have no recipients, so the browser console has none to
  manage.

## Identity

An identity is the private key that matches a recipient and decrypts a store
file. It stays on the device that holds it and is never part of a store.

- The Android app generates its own keys when it first needs them and keeps
  them in the phone's secure hardware or sealed under keys kept there; they
  never leave the phone. See
  [Keys and unlocking](../clients/android/_index.md#keys-and-unlocking).
- The [command line](../clients/cli/how-to-add-identity.md) reads identity files:
  age keys, SSH keys and keys on hardware tokens through age plugins such as
  [age-plugin-yubikey](../clients/cli/how-to-use-yubikeys.md). An identity is
  registered for one store or for every store.
- The browser extension decrypts with the command line's identities, and skips
  those protected by a passphrase, because it cannot ask for one; see
  [Identities](../clients/browser-extension/_index.md#identities).
- The browser console holds no key that decrypts values.

## Organization

An organization on a [pasejo server](../self-hosting/server.md) shares remote
stores among its members. Its membership, roles, devices and policies are
entries of a signed membership log, which every client replays and verifies
itself, so a server that altered the log would be detected. A client joining
an organization pins its fingerprint, which an admin hands out when the
organization is created.

- The [browser console](../clients/console/everyday-use.md) creates
  organizations, shows their members, teams, devices, stores and policies, runs
  pending actions, decides access reviews and verifies the audit log.
- The [command line](../organizations/_index.md) creates organizations and
  administers every part of them.
- The [Android app](../clients/android/everyday-use.md#server-set-up) joins one
  organization on one server.
- The browser extension reads an organization's stores through the command
  line's membership.

## Member

A member is a person in an organization with one role: `admin`, `approver`,
`auditor` or `member`. The role decides what the person may change in the
organization, while access to a store's secrets comes from grants (`reader`,
`writer` or `admin`) on that store. People join through auto-join, an
invitation or SCIM provisioning from the identity provider; see
[Members and roles](../organizations/members.md).

- The [browser console](../clients/console/everyday-use.md#tabs) lists members
  and teams, runs the actions that add and remove members, and lets reviewers
  decide access reviews.
- The [command line](../organizations/members.md) changes roles, teams, grants
  and invitations.

## Device

Every installation of a client that works with an organization is a device of
its own: a phone, a computer with the command line, or a browser with the
console. A device holds keys that never leave it, so a new phone or computer is
a new device. Each device shows a fingerprint, and an admin, an approver or the
person's own approved device admits it after comparing that fingerprint with the
one on the device's screen, unless the organization approves devices
automatically. A browser device receives only the keys for store and secret
names, never the keys that decrypt values; see
[Devices](../organizations/devices.md).

- The [Android app](../clients/android/everyday-use.md#approval-wait) shows its
  fingerprint and the command an approver runs while it waits for approval.
- The [browser console](../clients/console/everyday-use.md#pending-actions)
  approves a device after you type the fingerprint shown on it.
- The [command line](../organizations/devices.md#fingerprints-and-approval)
  approves and revokes devices.
- The browser extension is no device of its own: it reads remote stores as the
  command line's device on the same computer.

## Policy

Policies restrict what devices may do with the secrets of an organization's
stores: copying to the clipboard, printing, exporting, using store files, how
old a client may be and how well a device must protect its keys. Admins set them
in the membership log, every client enforces them before it releases a value,
and the server enforces those that need no client's cooperation. A server's
operator and a device's management can tighten them further. Store files belong
to no organization, so the policies leave them alone, with the exceptions listed
under [Policies](../organizations/policies.md).

- The [Android app](../clients/android/_index.md#managed-configuration) enforces
  the organization's policies and adds those its managed configuration sets.
- The [browser extension](../clients/browser-extension/everyday-use.md#stores-on-a-pasejo-server)
  shows which policy refused a fill and who set it.
- The [browser console](../clients/console/everyday-use.md#policies) lists the
  policies in force, who set each one, and their history.
- The [command line](../organizations/policies.md#changing-policies) sets them
  and enforces them.

## Configuration

Each client keeps its settings on the device it runs on, and none of them is
shared with the other people who use the same store. The command line keeps
its stores, identities and hooks in a configuration file of its own, the
Android app keeps its settings on the phone, where managed configuration can
set some of them, and the browser extension keeps its options in the browser.
