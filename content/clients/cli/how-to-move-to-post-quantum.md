---
title: "Move a store to post-quantum recipients"
description: "Replace the classic recipients of a file store with post-quantum age keys in one step."
weight: 13
---

A file store encrypted to post-quantum recipients stays confidential even against somebody who records the store file today and breaks its keys with a quantum computer later. pasejo encrypts natively to age's hybrid ML-KEM-768 + X25519 recipients (`age1pq1…`) and to the tagged post-quantum recipients of hardware tokens (`age1tagpq1…`). Every other recipient is classic: age X25519 keys (`age1…`), SSH keys, `age1yubikey1…` and `age1tag1…`.

age encrypts a file to post-quantum or to classic recipients, never to both, because whoever breaks the classic key could then read what the post-quantum keys protect. A store therefore moves to post-quantum keys in one step that replaces all of its recipients at once.

## Post-quantum keys

Create a post-quantum identity and its recipient with `age-keygen -pq`:

```shell
age-keygen -pq --output ~/.local/share/pasejo/identities/my-identity.age
age-keygen -y ~/.local/share/pasejo/identities/my-identity.age > ~/.local/share/pasejo/recipients/my-recipient.age
```

The recipient is a single line starting with `age1pq1`, about 1,960 characters long. On a YubiKey, age-plugin-yubikey 0.6.0 and later generate a tagged post-quantum identity (`--type tagpq`, the default), whose recipient starts with `age1tagpq1`; see [Use YubiKeys](how-to-use-yubikeys.md). SSH keys have no post-quantum form.

## New stores

A store without recipients takes post-quantum recipients only. A classic recipient is refused:

```console
$ pasejo recipient add --file classic.pub
Error: The recipient 'age1fvz87c09lhm74w3p…vs0d22sh' is classic: whoever breaks its key with a quantum computer could decrypt the store. Use a post-quantum recipient (age1pq1..., age1tagpq1...) or accept a classic store with '--allow-classic'.
```

`pasejo recipient add --allow-classic` accepts it, for example while a member of the store has no post-quantum key yet. From then on, every command that writes the store prints a warning that names one of its classic recipients:

```console
$ pasejo secret add web
Added secret at 'web'
The store 'demo' is encrypted to the classic recipient 'age1fvz87c09lhm74w3p…vs0d22sh': whoever breaks its key with a quantum computer could decrypt the store. Move the store to post-quantum recipients with 'pasejo recipient add --replace ...'.
```

The warning appears once per command.

## Moving an existing store

1. Collect a post-quantum recipient from every person and device that reads the store, and write them into one file, one recipient per line.
2. Add your own post-quantum identity to the store or globally with [`pasejo identity add`](how-to-add-identity.md), next to the classic identity that opens the store today.
3. Replace every recipient in one write:

   ```shell
   pasejo recipient add --file post-quantum-recipients.txt --replace
   ```

   ```console
   Recipient for 'age1fvz87c09lhm74w3pj96vavcrjy8epv2jlzzc63czqw5x705mxpvs0d22sh' removed
   Recipient for 'age1pq1sqyzfk06834je…' added
   Recipient for 'age1pq175dphjk99pmpy…' added
   ```

4. Remove the classic identity once every place that reads the store opens it with a post-quantum one.

`--replace` makes the given keys the store's only recipients, and writes the store only when one of its configured identities opens the result. Without a matching identity the store stays unchanged:

```console
Error: None of the store's identities can decrypt the store encrypted to the new recipients, so the store was left unchanged. Add the identity of one of the new recipients with 'pasejo identity add ...' first.
```

Adding a single post-quantum recipient to a store that has classic recipients, without `--replace`, is refused:

```console
Error: Cannot encrypt store

Caused by:
    The post-quantum recipient 'age1pq1sqyzfk06834je…zchg27rs' cannot be combined with the classic recipient 'age1fvz87c09lhm74w3p…vs0d22sh': whoever breaks the classic recipient's key could decrypt the store. Replace every recipient at once with 'pasejo recipient add --replace ...'.
```

A YubiKey slot holding an `age1yubikey1…` identity stays classic. Generate a tagged post-quantum identity in another slot with age-plugin-yubikey 0.6.0 or later and put its `age1tagpq1…` recipient in the file in place of the old one.

## Old copies of the store

Earlier versions of the store file, in backups, in a Git history or on other computers, stay encrypted to the classic recipients and open with the classic identities. Replacing the recipients protects what is written from then on. Change the secrets that matter at their source and write them again if those old copies are a concern.

## Remote stores

The recipients of a remote store on a pasejo server belong to the devices of an organization, and each device changes its own key. See [Post-quantum keys in organizations](../../organizations/post-quantum.md).
