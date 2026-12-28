---
title: "Post-quantum keys"
description: "Require post-quantum wrappings of store keys, move devices to post-quantum keys and purge classic wrappings from the server."
weight: 4
---

An organization that requires post-quantum wrappings hands a remote store's keys only to devices whose keys resist a quantum computer, so a server database recorded today cannot be opened later by breaking classic keys. Getting there takes three steps: every device changes to a post-quantum key with `pasejo server keys`, an admin turns on `pasejo org settings --pq-wrappings true`, and a store admin removes the classic wrappings left on the server with `pasejo store purge`.

## Post-quantum and classic devices

The server keeps one wrapping of a store's keys per device and key epoch, encrypted to the device's key. A wrapping is post-quantum when only a post-quantum key opens it, and the server tells the two kinds apart from the wrapping's bytes without opening it.

| Device | Post-quantum key | Classic key |
|---|---|---|
| CLI | an age recipient `age1pq1…`, or a tagged hardware recipient `age1tagpq1…` | an age X25519 recipient, an SSH key, an `age1yubikey1…` or `age1tag1…` recipient, or the recipient of another age plugin |
| Android app | the X-Wing identity (ML-KEM-768 + X25519, `age1pq1…`) | the X25519 key of a phone set up before post-quantum keys, until its next unlock in the app [moves](../clients/android/_index.md#move-to-post-quantum-keys) them |
| Kubernetes bridge | the hybrid age identity `pasejo-bridge keygen` writes | a device file holding an X25519 identity |
| Browser console | an X-Wing key (ML-KEM-768 + X25519), which the console creates for every browser device | none |
| Paper device | the hybrid age identity `org paper-device create` writes | none |

`pasejo server login` takes the device's recipient from `--recipient`, or else from the first global identity it can derive one from, a post-quantum identity included. It and `pasejo server keys` take a classic recipient only with `--allow-classic`, and an organization requiring post-quantum wrappings refuses such a device. [Move a store to post-quantum recipients](../clients/cli/how-to-move-to-post-quantum.md) shows how to create a post-quantum age identity.

## Changing a device's key

`pasejo server keys` changes the recipient this device's store keys are wrapped to, in every organization of the server:

```shell
pasejo identity add --global --file ~/.local/share/pasejo/identities/my-identity.age
pasejo server keys --recipient age1pq1…
```

Without `--recipient`, the command takes the recipient of the first global identity. The device signs the change in each organization's membership log itself, so no admin approves it again, and the device keeps its identifier. A hardware attestation recorded for the old recipient is dropped with it.

Stores whose keys the device held then get new keys, wrapped to the new recipient, once a store admin runs `pasejo org actions --run`. Until then the device opens those stores with its old identity, so keep the old identity configured until the rotation has run.

The Android app changes its device's key without a command: the unlock that [moves a phone to post-quantum keys](../clients/android/_index.md#move-to-post-quantum-keys) changes the key of its server device to the X-Wing identity, and the stores the device held get new keys the same way as after `server keys`.

## Requiring post-quantum wrappings

An admin turns the requirement on for one organization:

```shell
pasejo org settings --pq-wrappings true
```

The browser console has the same setting, **Post-quantum keys only**, on its [Settings tab](../clients/console/everyday-use.md#settings).

While it is on:

- devices with classic keys, and a classic recovery recipient, receive no store keys;
- the membership log refuses to add a device with a classic key, to change a device to a classic key and to set a classic recovery recipient, and pasejo answers `The organization requires post-quantum wrappings: use a post-quantum recipient (age1pq1..., age1tagpq1...).`;
- the server refuses every upload of a classic wrapping.

When the setting turns on, pasejo names how many active devices still have classic keys:

```console
2 active devices have classic recipients and receive no store keys until they change their keys with 'pasejo server keys --recipient age1pq1...'.
```

The setting cannot turn on while the organization's recovery recipient is classic; set a post-quantum one first with `pasejo org recovery set age1pq1…`. With `--two-admin true` the change needs a second admin's signature, like every settings change.

### Server-wide requirement

A server operator can require post-quantum wrappings of every organization on the server with `require_pq_wrappings` under `[orgs]` in the [server configuration](../self-hosting/server.md#configuration):

```toml
[orgs]
require_pq_wrappings = true
```

The server then refuses every upload that carries a classic wrapping, whatever the organization's own setting says. The setting does not change the organizations' membership logs: clients there still count classic devices as entitled to store keys and try to wrap keys for them, and the server refuses such an upload. Turn on `--pq-wrappings` in each organization as well, so clients leave classic devices out.

## Purging classic wrappings

Wrappings stored before the change stay on the server. While the server holds a wrapping of a remote store's keys that a classic key opens, every command on that store warns once:

```console
The server still holds wrappings of the keys of the remote store 'team' that a classic key opens: whoever breaks that key with a quantum computer could decrypt the store. Delete them with 'pasejo store purge'.
```

A store admin removes them:

```shell
pasejo store purge --store team
```

`store purge` runs the store's pending actions, which give the store new keys once a device changed its key or lost its entitlement, and rewrites every entry under the current keys. The server then deletes every classic wrapping of the store, of every epoch, together with the entry versions written under keys those wrappings exposed, and pasejo reports the counts:

```console
Deleted 3 classic wrappings and 12 object versions of the store 'team'.
```

The purge is refused while a device or the recovery recipient that is entitled to the store's keys is still classic, and pasejo names them. Each such device changes its key with `pasejo server keys`, or the organization requires post-quantum wrappings, which takes the classic devices' entitlement away. The server refuses a purge from anybody but an admin of the store.

Copies of the server's database and exports of the organization made before the purge still hold the classic wrappings and the deleted entry versions.
