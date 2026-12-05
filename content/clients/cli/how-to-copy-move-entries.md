---
title: "Copy and move entries between stores"
description: "Copy or move a secret or a one-time password into another store with --to-store, and see who can read it there."
weight: 13
---

[pasejo secret copy](../../commands/pasejo-cmd-secret.md) and `pasejo secret move` copy or move one secret, and [pasejo otp copy](../../commands/pasejo-cmd-otp.md) and `pasejo otp move` one one-time password, under the same or a new name. With `--to-store NAME` the entry goes into another store. A copy there is encrypted for the target store's readers and becomes readable by every one of them, whoever could read the source. Passkeys have no copy or move command.

## Within one store

Without `--to-store`, both names belong to the selected store (`--store`, else the default store):

```shell
pasejo secret copy web/example web/example-old
pasejo secret move web/example-old archive/example
pasejo otp move github github/personal
```

## Into another store

`--store` selects the source and `--to-store` the target. The second name is the entry's name in the target store, which may equal the first:

```shell
pasejo secret copy --store personal --to-store work web/example web/example
pasejo otp move --store personal --to-store work github github
```

pasejo confirms each transfer with the names in both stores, for example `Copied secret 'web/example' from store 'personal' to 'web/example' in store 'work'` or `Moved one-time password 'github' from store 'personal' to 'github' in store 'work'`.

A `--to-store` that names the selected store itself is a copy or move within that store. Two registrations that point to the same store file are refused with `Stores '…' and '…' use the same file '…'. Copy within one store by leaving out --to-store.`

When the target already holds an entry under the name, pasejo asks `Overwrite existing secret?` (or `Overwrite existing one-time password?`) and stops when the answer is no. Without a terminal to ask on, as in a script, it stops with `Cannot get user confirmation from non-terminal input. Use --force to skip confirmation.` `--force` overwrites without asking. A name the source lacks fails with `No secret found at '…'` or `No one-time password found at '…'`.

A one-time password is copied with its settings, and an HOTP entry with its current counter. From then on each store advances its own counter.

## Readers of the copy

The target store decides who can read the copy:

- in a file store, every [recipient](how-to-add-recipient.md) of that store, because pasejo encrypts the whole store file to its recipients when it writes the entry;
- in a remote store, every member of the organization who holds a grant on that store, directly or through a team; see [Members and roles](../../organizations/members.md). The organization's recovery identity, where an admin set a recovery recipient, also decrypts every store of the organization with `pasejo org recover`.

Before it writes anything, pasejo compares the readers of both stores. When they differ, in either direction, it names the target's readers: a recipient by its name and public key, a member by email address, and a machine as `machine:NAME`. A copy from `personal`, encrypted to `me`, into `work`, encrypted to `me` and `alice`, prints:

```text
Store 'work' has other readers than store 'personal': me (age1prf55x6vcvyak78yu333zh4tr3jmps69jdxk3n9jntnrsya4rdcqsjvqvs), alice (age1660w75ere26vsh8t7vq2u2ffvyujzr8azrz6m3nkxnum62phs5kqfk5cl9)
```

The list is a notice and asks nothing: the copy goes ahead, so check the target's readers before copying anything that must stay with fewer people. Two file stores with the same set of recipients, or two remote stores of one organization with the same members holding grants, produce no notice. A file store and a remote store always differ.

## File stores and remote stores

Both commands work between any two registered stores: two file stores, a file store and a [remote store](../../organizations/_index.md), or two remote stores, also of different organizations or servers. A remote store needs a session with its server, as for every other command on it.

Copying or moving an entry out of a remote store into a file store, or into a store of another organization, counts as an export under the source organization's [policies](../../organizations/policies.md#policy-keys). When the organization sets `export_allowed` to `false`, pasejo refuses with `… does not allow exporting or decrypting its stores.` Between two stores of one organization, `export_allowed` does not apply. When an organization that the installation holds remote stores of sets `file_stores_allowed` to `false`, file stores cannot be opened at all, so they can be neither source nor target.

Copying a whole file store to a server is a task of its own: [Move a file store to a server](how-to-migrate-store.md).

## Locks, hooks and failures

Both stores stay locked from their pull hooks until both are written, so other pasejo commands on either store wait. The pull [hooks](../../guides/how-to-use-hooks.md) of both file stores run before the entry is read. After the write, the push hooks run for the target, and for the source as well when the entry was moved; a copy leaves the source file unchanged and runs no push hook for it.

A move writes the target first and removes the entry from the source afterwards. When the removal fails, pasejo reports `Wrote '…' to store '…', but could not remove '…' from store '…': the entry now exists in both stores.` with the cause below it, and the entry is in both stores until it is removed from the source with `pasejo secret remove` or `pasejo otp remove`. A failure before the target is written changes neither store.
