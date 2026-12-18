---
title: "Data export"
description: "Export a hosted organization as a signed archive and import it into a pasejo-server you run yourself, with the same membership log, stores and audit trail."
weight: 3
---

An admin can export a hosted organization as one signed archive and import it into a [pasejo-server](../self-hosting/server.md) you run yourself. The imported organization keeps its membership log and genesis, its stores with their history, and its audit trail, so devices keep their keys and the organization's fingerprint stays the same. The export stays available in every subscription state, including a [lapsed or disabled](organizations.md#when-a-subscription-lapses) subscription, until the organization is deleted.

## What the archive holds

The archive holds what the service holds, which is ciphertext and metadata; it decrypts nothing.

- The membership log, every store with all its index versions, the kept object versions, the key wrappings and the chain links between key epochs.
- The user records of members and device owners, because the log names people by their identifiers.
- The audit chain and its checkpoints with their co-signatures, and access reviews.

Sign-in state and pending requests stay behind: sessions, passkeys, recovery codes, account audit chains, pending enrollments, join requests and proposals are not exported. Passkeys are bound to app.pasejo.org and could not be used on another server anyway.

The service serves the archive at `GET /v1/orgs/{org}/export` and signs it with its checkpoint key. Only an admin's active device may export, and every attempt, refused ones included, is recorded in the organization's audit trail before anything is read, so the archive ends with its own export event.

## Importing into your own server

```sh
pasejo-server import FILE --source-key KEY
```

`--source-key` names the checkpoint key of the hosted service, which `GET https://app.pasejo.org/v1/server` publishes as `checkpoint_key` and which your devices pinned when they registered. The import refuses an archive signed with any other key, in another format, or with changed bytes. Before it writes anything, the import checks the archive the way clients check a server: it replays the membership log from its genesis, verifies every store index and its chain, checks that the objects of the latest index are complete, and recomputes the audit chain and every checkpoint signature. It writes everything in one transaction or nothing, and refuses an organization, store or user that already exists on your server.

Your server then signs every imported checkpoint again with its own checkpoint key and records the import, with the source key and the archive's digest, in the organization's audit trail. Clients that pin your server's key verify the whole chain, from the point they trusted before the move as well as from its start.

## After the move

Each device registers your server with `pasejo server login` and signs in through the sign-in your server offers. The devices keep their keys and their pins of the store indexes, so they read the same values as before and refuse a rolled-back index as they did on the hosted service.

## Leaving as file stores

`pasejo org recover` decrypts every store with the organization's [recovery identity](account.md#recovering-keys) and writes each as a [file store](../get-started/concepts.md#store), and `pasejo store decrypt --yes-i-know` prints one store in cleartext on a device that holds its keys. Both keep working while the subscription is lapsed or disabled.
