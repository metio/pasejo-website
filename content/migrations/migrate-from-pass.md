---
title: "Migrate from pass"
description: "Import every secret of a pass store into pasejo with pasejo import pass."
weight: 1
---

`pasejo import pass` reads a pass store directory, decrypts every `.gpg` file
with GnuPG and writes the secrets into a pasejo store in one step. The store
keeps its secrets under the same names, so `email/work.gpg` becomes
`email/work`.

Only the command line imports a pass store. The Android app reads the imported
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

A pass store is encrypted to GnuPG keys, which cannot be recipients of a pasejo
store, so the import does not read `.gpg-id` files. Add the age or SSH keys of
the other readers with `pasejo recipient add`.

GnuPG must be able to decrypt the pass store on this machine: the import runs
`gpg` once for every file, and GnuPG's agent asks for the passphrase or the
smartcard PIN as it does for `pass show`.

## Importing the store

Without a directory, the import reads `$PASSWORD_STORE_DIR`, else
`~/.password-store`, as pass does:

```console
$ pasejo import pass
Secrets imported: 2
$ pasejo secret list
email/work
example.com
```

Pass the directory to read another store, and `--gpg` to run another GnuPG
program, such as `gpg2`:

```shell
pasejo import pass ~/work-passwords --gpg gpg2
```

Each secret is imported as pass stores it: the password on the first line and
every other line below it, so fields such as `login:` and `url:` keep working
in pasejo.

```console
$ pasejo secret show example.com
hunter2
login: alice
url: https://example.com/
otpauth://totp/example.com:alice?secret=JBSWY3DPEHPK3PXP&issuer=example.com
```

The import decrypts every file before it opens the pasejo store. A file GnuPG
cannot decrypt, a plaintext that is not text and a file whose first line is
empty each stop the whole import, and the store stays as it was. The store's
pull hooks run before the import and its push hooks after it, as for every
other command that changes a store.

## Secrets that already exist

An import into a store that already holds a secret of the same name is refused
and changes nothing:

```console
$ pasejo import pass
Error: These secrets already exist: email/work, example.com. Use --force to overwrite them or --skip-existing to keep them. Nothing was imported.
```

`--skip-existing` keeps the existing secrets and imports the others; `--force`
overwrites them. A one-time password of the same name counts as an existing
secret.

## One-time passwords

pass-otp keeps an `otpauth://` URL as a line of the secret. The import keeps
that line as it is and does not create a pasejo one-time password from it, so
`pasejo otp show` knows nothing about it yet. Add a one-time password of the
same name from the URL, here the fourth line of the secret:

```console
$ pasejo otp add example.com --url "$(pasejo secret show example.com --line 4)"
Added one-time password at 'example.com'
```

Once `pasejo otp show example.com` prints the code, you can remove the line
with `pasejo secret edit example.com`.

## What stays behind

- `.gpg-id` files and the GnuPG keys they name.
- The `.git` and `.extensions` directories, which the import skips, and with
  them the store's Git history. To keep a pasejo store in Git, see
  [How to use pasejo with Git](../clients/cli/how-to-use-pasejo-with-git.md).
- Files other than `.gpg` files.

The [command reference](../commands/pasejo-cmd-import.md#pass) describes every
option.
