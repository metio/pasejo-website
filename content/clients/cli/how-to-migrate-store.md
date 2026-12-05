---
title: "Move a file store to a server"
description: "Copy a file store into a remote store of an organization with pasejo store migrate."
weight: 13
---

[pasejo store migrate](../../commands/pasejo-cmd-store.md) copies the secrets, one-time passwords and passkeys of a file store into a new remote store of an [organization](../../organizations/_index.md) on a [pasejo server](../../self-hosting/server.md), and points the store's registration at the remote copy. The store keeps its name, so every command that named it reaches the remote store afterwards. The store file stays where it was, unchanged.

## Prerequisites

- The installation is signed in to the server (`pasejo server login URL`), and the organization is registered on it, through `pasejo org create` or `pasejo org join`. Any member of the organization may create stores, within the store and storage limits of the organization's [plan](../../self-hosting/plans.md) where the server sets one.
- The store is a file store that this installation can decrypt with its identities. A store that is already remote is refused with `The store '…' is a remote store; recipients, hooks and merges do not apply to it.`
- When the installation already holds a remote store of an organization whose policy sets `file_stores_allowed` to `false`, file stores cannot be opened at all, and so cannot be migrated either; see [Policies](../../organizations/policies.md).

## Migrate

Name the organization, by its name or its identifier as the installation registered it, and the store:

```shell
pasejo store migrate --to-remote my-org --store personal
```

Without `--store`, the default store is migrated. `--to-remote` is required, also when only one organization is registered.

The command then:

1. opens the file store the way every command does: it takes the store's lock, runs its pull hooks and decrypts it;
2. creates a remote store in the organization, labelled with the store's name, and grants the signed-in person the `admin` role on it;
3. writes every secret, one-time password and passkey, and the store's passkey settings, to the remote store in one commit;
4. rewrites the registration in the configuration: its path becomes the remote store's cache directory under the data directory, its pull and push hooks are removed, and it records the server, the organization and the remote store's identifier. Its name, its identities and the default store stay as they were;
5. prints how many entries it copied, for example `Copied 42 entries of 'personal' to the server. The store now refers to the remote copy; the file /home/me/stores/personal.age is unchanged.`

## What is not copied

The store's recipients are not carried over. Access to a remote store comes from grants in the organization, and right after the migration only the person who ran the command holds one. Give others access as a store admin with `pasejo store grant`, by email address, team name or `machine:NAME`, and a role of `reader`, `writer` or `admin`:

```shell
pasejo store grant alice@example.com writer --store personal
```

They register the store on their own installations with `pasejo store add-remote`, using the identifier that `pasejo org stores` lists. [Members and roles](../../organizations/members.md) describes the roles in full.

The hooks are dropped because remote stores run none: the server holds the store, and a Git repository no longer has to carry it.

## The old store file

Nothing deletes the store file or the copies of it that hooks pushed to other places, such as a Git repository. It still decrypts for everyone among its recipients, with the secrets as they were at the migration. Once the remote store holds everything you expect, delete the file, and remove it from the repositories it was synchronized to, if no one is to read it any more.

When the migration fails after the remote store has been created, for example because the server refuses the commit, the registration still points at the store file. Running the command again creates another remote store; the empty one from the failed attempt stays in the organization.
