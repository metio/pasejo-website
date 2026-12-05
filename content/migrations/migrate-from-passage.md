---
title: "Migrate from passage"
description: "Import the secrets and recipients of a passage store into pasejo with pasejo import passage."
weight: 2
---

`pasejo import passage` reads a passage store directory, decrypts every `.age`
file with your age identities, and writes the secrets into a pasejo store
together with the recipients of the store's `.age-recipients` file. passage
does not need to be installed.

Only the command line imports a passage store. The Android app reads the
imported secrets afterwards, from a store file once the phone is one of its
recipients (see [Existing store
files](../clients/android/everyday-use.md#existing-store-files)) or from a store
on a server where the phone is an approved device.

## Before you start

The import needs a pasejo store that you can decrypt and encrypt:

1. [Add a store](../clients/cli/how-to-add-store.md).
2. [Add your identity](../clients/cli/how-to-add-identity.md) to it.
3. [Add yourself as a recipient](../clients/cli/how-to-add-recipient.md).

The identity that decrypts the passage store can be the one pasejo uses, or a
separate file passed to the import with `--identity`.

## Importing the store

Without arguments, the import reads `$PASSAGE_DIR`, else `~/.passage/store`,
and decrypts with `$PASSAGE_IDENTITIES_FILE`, else `~/.passage/identities`, as
passage does:

```console
$ pasejo import passage
Recipient for 'age1pkw24s2qdr2hkn9q3sgdtfw8tnkvuqk9f58jskfvxt78la5ruarqk3tfyd' added
Secrets imported: 3
Warning: these directories have recipients of their own, which were not carried over, so every recipient of the store can read their secrets now: shared
$ pasejo secret list
email/work
example.com
shared/wifi
```

Pass the directory to read another store, and `--identity` once for every
identity file that decrypts it:

```shell
pasejo import passage ~/team-store --identity ~/.passage/identities --identity ~/yubikey-identity.txt
```

Identity files of age plugins and passphrase-protected identity files work as
elsewhere in pasejo. Each secret is imported as passage stores it: the password
on the first line and every other line below it.

The import decrypts every file before it opens the pasejo store. A file that
cannot be read or decrypted, a plaintext that is not text and a file whose
first line is empty each stop the whole import, and the store stays as it was.
The store's pull hooks run before the import and its push hooks after it.

## Recipients

The recipients of the store directory's own `.age-recipients` file are added to
the pasejo store, so everybody who could read the passage store can read the
imported secrets. `--no-recipients` keeps the pasejo store's recipients as they
are.

A pasejo store has one set of recipients. passage encrypts the secrets of a
directory with its own `.age-recipients` file to those recipients only; the
import adds the secrets of such a directory to the store and names the
directory in a warning, as for `shared` above, because every recipient of the
store can read them afterwards. Import such a directory into a store of its own
when its secrets should stay with its own recipients:

```shell
pasejo import passage ~/.passage/store/shared --store shared
```

A store on a pasejo server grants access through its organization, so the
import adds no recipients there and says so.

## Secrets that already exist

A secret of the same name in the pasejo store refuses the whole import.
`--skip-existing` keeps the existing secrets and imports the others; `--force`
overwrites them.

## What stays behind

- `otpauth://` lines stay lines of the secret. Add a pasejo one-time password
  from such a line with `pasejo otp add <name> --url <URL>`, as shown in
  [Migrate from pass](migrate-from-pass.md#one-time-passwords).
- The `.git` and `.extensions` directories, which the import skips, and with
  them the store's Git history.
- The recipients of `.age-recipients` files below the store directory.

The [command reference](../commands/pasejo-cmd-import.md#passage) describes
every option.
