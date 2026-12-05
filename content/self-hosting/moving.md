---
title: "Moving an organization"
description: "Move an organization from one pasejo-server to another with a signed archive: who may export it, what the archive holds, pasejo-server import and its checks, the new checkpoint key, and what members do afterwards."
weight: 8
---

An organization moves between pasejo servers as a signed archive. An admin exports it from the old server, and the operator of the new server loads it with `pasejo-server import`, which verifies the archive the way clients verify what a server serves and signs its checkpoints again with the new server's checkpoint key. Values stay encrypted to the members' devices the whole way, so neither the archive nor either server can read a secret. Devices keep their keys and their access to stores, the organization keeps its genesis, and members sign in at the new server, whose checkpoint key replaces the old server's.

## Before the move

The new server has to sign people in as the same users the old server knew. The membership log names members by user identifier, and the archive carries each user's identity at the identity provider (issuer and subject). Check three things before exporting:

- **Same identity provider.** Configure the new server's `[oidc]` table with the same issuer, so a member's sign-in arrives with the issuer and subject the archive holds. A person signing in through another identity provider becomes a new user, whom the log does not name.
- **No early sign-ins.** A person who signs in at the new server before the import gets a user there under their identity, and the import then refuses the archive, because that identity belongs to another user than the one the log names.
- **Passkey accounts.** The archive carries no passkeys and no recovery codes, so a person whose account signs in with passkeys (issuer `urn:pasejo:passkey`) cannot sign in to that account at the new server.

On a server that holds organizations to [plans](plans.md#subscription-status), the export works while the organization is active, past due or in the read-only phase of a lapse. A disabled organization cannot be exported; it keeps only its membership log and recovery data, which [`pasejo org recover`](../commands/pasejo-cmd-org.md) decrypts with the organization's recovery identity.

## Exporting

Only an admin exports, from a device that is active in the organization. The server answers members, approvers, auditors, paper devices and break-glass sessions with `forbidden`. It records every export as `org.export` in the organization's [audit log](audit.md), and every export it refuses because of the caller's role as `org.export` with the outcome `denied`. The successful event is recorded before the archive is read, so the archive's audit chain ends with the request that made it.

With the CLI, [`pasejo org export`](../commands/pasejo-cmd-org.md#moving-to-another-server) writes the archive to a file and prints the old server's checkpoint key on standard output, as the CLI pinned it at its first sign-in:

```sh
key=$(pasejo org export --org acme --output acme.json)
```

The CLI refuses to replace an existing file unless `--force` is given, writes the file with mode `0600`, and writes nothing when the download breaks off. Before it keeps the file, it checks that the server answered an organization archive and that the archive names the checkpoint key pinned for the server. It does not verify the archive's signature; the import does.

Without the CLI, an admin's authenticated client calls `GET /v1/orgs/{org}/export`, which answers the archive as `application/json` with the file name `pasejo-<org>.json`. The old server's checkpoint key is `checkpoint_key` in `GET /v1/server` and in each CLI configuration that registered the server.

The server reads the organization in several steps. When the organization changes while it reads, it reads again, and after five attempts it answers `conflict` with "the organization kept changing during the export; export it again". The server builds the archive in memory, the CLI streams it to disk and accepts at most 4 GiB, and the import reads the whole file into memory.

## Archive contents

The archive is a JSON file `{"format": "pasejo-org-export/v1", "key": …, "signature": …, "archive": {…}}`. `key` is the old server's checkpoint key, `{"algorithm": "mldsa87-p384", "key": …}`, and `signature` is that key's [composite signature](../organizations/composite-signatures.md) over the exact bytes of `archive`, with the context `pasejo:export/v1`.

| The archive holds | The archive leaves out |
|---|---|
| The membership log from genesis, with every member, device, team, setting and policy it records | Sessions, nonces and sign-in flows |
| Every store: its head, lookup object, every index version, the kept versions of each encrypted object, the key wrappings and the epoch chain | Passkeys and recovery codes |
| The organization's audit chain with its checkpoints and their co-signatures | SCIM tokens |
| Access reviews | Pending enrollments, join requests and proposals, which members repeat |
| SCIM users and groups, deleted ones included, so a user SCIM suspended stays suspended | Invitations, the organization's audit webhook and its plan record |
| The user records of members, device owners and SCIM users: identifier, issuer, subject, email, name, whether the user is a machine, whether it is active, and when it was created | |

Objects, the index, the lookup object and the key wrappings are ciphertext that only the members' devices open, so the file reveals no secret and no secret or store name. It does name the organization's members with their email addresses and identities and holds the organization's audit history, so keep it like any other confidential file and delete it after the import.

## Importing

The operator of the new server runs the import on its host, with the server's configuration:

```sh
pasejo-server import acme.json --source-key "$key"
```

`--source-key` is the old server's checkpoint key: the unpadded base64url of its 2689-byte composite public key, 3586 characters, the form clients pin and `pasejo org export` prints. The import trusts no key it finds in the file: it refuses an archive the named key did not sign, and refuses a value that is not a composite public key with "--source-key must be a base64 composite ML-DSA-87 and P-384 public key". `--config` (or `PASEJO_SERVER_CONFIG`) names the configuration file as for every `pasejo-server` command, and the import applies the database migrations before it writes.

After the signature, the import checks the content as clients do and refuses the archive at the first check it fails:

- the membership log replays from genesis and belongs to the organization the archive names;
- the stores are exactly those the log creates, each index version passes the log's checks and extends the version before it, and each store's head and lookup object match its last index version;
- every object is named by an index version, uses a known key epoch and stays within the server's size and history limits, every entry of the last index has an object, and the wrappings and chain links name known epochs;
- the audit chain recomputes from its first event, or from the checkpoint before its first kept event when the old server pruned it, every checkpoint is signed by the source key, names this organization, its own position and a log head the log holds, and every co-signature verifies under the key the log records for its device;
- no review, user, SCIM user or SCIM group appears twice.

The import writes in one transaction, so a refused archive leaves nothing behind. Besides a failed check, it refuses an archive when the organization or one of its stores already exists on the new server, and when a user's identifier exists there with another identity or the user's identity belongs to another user there:

| Refusal | Cause |
|---|---|
| `the archive is refused: the archive is signed by another server key than the one named` | `--source-key` names another key than the one that signed the archive |
| `the archive is refused: the archive's signature does not verify` | The archive was changed after the export |
| `the archive is refused: the archive has format …, expected pasejo-org-export/v1` | The file names another archive format |
| `the archive is refused: the file is not an organization archive: …` | The file is not an archive |
| `organization … exists on this server` | The organization was imported already, or has the same identifier |
| `store … exists on this server` | A store of the archive exists on this server |
| `user … exists on this server with another identity, or its identity belongs to another user` | A member signed in at the new server before the import, or the new server knows the user under another identifier |

A successful import prints the organization's identifier and name, its genesis hash, how many stores and audit events it loaded, and the new server's checkpoint key. The command logs each database migration it applies as a JSON line on standard error before it starts. An import into a fresh SQLite database, with the 3586-character checkpoint key left out:

```text
$ pasejo-server --config new.toml import acme.json --source-key "$key"
imported organization 895bff4c16f099f22a1eec6cf4b44368 (Acme)
genesis: RdynWmRRUe4ARamiH8o9P4_jdUTEU67ISN85hxZm9j4
2 stores, 57 audit events
checkpoint key: …
```

Running the same import again is refused, and nothing changes:

```text
$ pasejo-server --config new.toml import acme.json --source-key "$key"
error: organization 895bff4c16f099f22a1eec6cf4b44368 exists on this server
```

The import signs every checkpoint of the archive again with the new server's checkpoint key and keeps their payloads and co-signatures. It then records `org.import` in the organization's audit chain, with the detail `source key <old key>, archive <SHA-256 of the signed archive>`, and checkpoints that event at once, so the chain shows where the organization came from and which archive brought it.

An imported organization has no plan record, so a server with a `[plans]` table treats it as unlimited until the operator sets one with [`pasejo-server plan set`](plans.md#setting-plans-by-hand).

## After the move

The organization keeps its identifier, its genesis hash, its log and every store version, so its devices keep their store keys and what clients pinned of the organization still verifies. The audit chain verifies under the new server's checkpoint key and no longer under the old one; a client that verified the chain up to an event on the old server continues from that event, because the checkpoint payloads are unchanged.

Clients pin a server's checkpoint key at their first sign-in and refuse a server that presents another one, with "The checkpoint key of … differs from the one pinned at the first sign-in", so a new server under the old address is refused by every client registered there. Give members the new server's address and the checkpoint key the import printed. The protocol lets a device sign in at the new server with its existing keys and keep its pins, but the CLI has no command that moves an existing server registration, with its device, to another server.

Admins set up again what the archive leaves out:

- a SCIM token for the identity provider, with `pasejo org scim-token create`, and the identity provider's SCIM client pointed at `<new public_url>/scim/v2/<organization id>` (see [SCIM provisioning](../organizations/members.md#scim-provisioning));
- the audit webhook, with `pasejo org webhook set`;
- open invitations, with `pasejo org invitation create`;
- proposals that waited for a second admin, which admins propose again, and pending enrollments and join requests, which members repeat.
