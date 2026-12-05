---
title: "Migrate from gopass"
description: "Import the secrets of a gopass store, with the age or the gpg backend, into pasejo with pasejo import gopass."
weight: 3
---

`pasejo import gopass` reads a gopass store directory and writes its secrets
into a pasejo store in one step. It reads stores of both gopass backends: a
directory holding `.age` files is decrypted with age identities, like a passage
store, and any other directory with GnuPG, like a pass store. gopass does not
need to be installed.

Only the command line imports a gopass store. The Android app reads the imported
secrets afterwards, from a store file once the phone is one of its recipients
(see [Existing store
files](../clients/android/everyday-use.md#existing-store-files)) or from a store
on a server where the phone is an approved device.

## Before you start

The import needs a pasejo store that you can decrypt and encrypt:

1. [Add a store](../clients/cli/how-to-add-store.md).
2. [Add your identity](../clients/cli/how-to-add-identity.md) to it.
3. [Add a recipient](../clients/cli/how-to-add-recipient.md) for everybody who
   should read the secrets, yourself included.

What decrypts the gopass store depends on its backend:

- **age backend**: gopass keeps its identities in a keyring,
  `$XDG_CONFIG_HOME/gopass/age/identities` (by default
  `~/.config/gopass/age/identities`), an age file encrypted with a passphrase.
  The import reads that keyring unless `--identity` names other identity files,
  and age asks for the keyring's passphrase. The keyring keeps identities of
  age plugins together with their recipients on one line, which pasejo cannot
  read; pass the plugin's own identity file with `--identity` instead.
- **gpg backend**: GnuPG must be able to decrypt the store on this machine. The
  import runs `gpg`, or the program `--gpg` names, once for every file, and
  GnuPG's agent asks for the passphrase or the smartcard PIN.

## Importing the root store

Without a directory, the import reads gopass's root store where gopass finds
it: `$PASSWORD_STORE_DIR`, else `~/.password-store` when that directory exists,
else `~/.local/share/gopass/stores/root` (below `$XDG_DATA_HOME` when it is
set). An import of an age store with a separate identity file looks like this:

```console
$ pasejo import gopass --identity gopass-identity.txt
Recipient for 'age18s02kk5vlj52lywk56ad578hyeyyjynt3mpd2tf0zsjmc6lgfsyscncee2' added
Secrets imported: 2
$ pasejo secret list
email/work
example.com
```

The import decrypts every file before it opens the pasejo store. A file that
cannot be decrypted, a plaintext that is not text and a secret without a
password each stop the whole import, and the store stays as it was. The store's
pull hooks run before the import and its push hooks after it.

## Mounted stores

gopass keeps every mounted store in a directory of its own, and
`gopass mounts` lists the mounted stores. Import each one with its directory,
into the same pasejo store or into one of its own:

```shell
pasejo import gopass ~/.local/share/gopass/stores/work --store work
```

Secrets keep their names relative to the directory, so the mount point is not
part of them.

## Secrets

The plaintext of a gopass secret has the password on the first line, as pass
and passage do, and is imported as it is. Secrets in the `GOPASS-SECRET-1.0`
format that gopass 1.10 wrote are converted: the `Password` header becomes the
first line, every other header a `<key>: <value>` line with the key in
lowercase, followed by the body.

```console
$ pasejo secret show email/work
s3cret
username: alice@example.org
Recovery codes are in the safe
```

## Recipients

For an age store, the recipients of the directory's own `.age-recipients` file
are added to the pasejo store; `--no-recipients` keeps the store's recipients as
they are. Recipients of `.age-recipients` files in directories below are not
added, and the import names those directories in a warning, because every
recipient of the pasejo store can read their secrets afterwards. A store using
the gpg backend is encrypted to GnuPG keys, which cannot be recipients of a
pasejo store; add the age or SSH keys of the other readers with
`pasejo recipient add`.

A store on a pasejo server grants access through its organization, so the
import adds no recipients there and says so.

## Secrets that already exist

A secret of the same name in the pasejo store refuses the whole import.
`--skip-existing` keeps the existing secrets and imports the others; `--force`
overwrites them.

## What stays behind

- `otpauth://` lines stay lines of the secret. Add a
  pasejo one-time password from such a line with
  `pasejo otp add <name> --url <URL>`, as shown in
  [Migrate from pass](migrate-from-pass.md#one-time-passwords).
- The gopass configuration, its mounts and the stores' Git history.

The [command reference](../commands/pasejo-cmd-import.md#gopass) describes
every option.
