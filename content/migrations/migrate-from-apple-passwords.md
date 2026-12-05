---
title: "Migrate from Apple Passwords"
description: "Export the passwords of Apple's Passwords app as CSV and import them, with their verification codes, using pasejo import apple-csv."
weight: 7
---

`pasejo import apple-csv` reads the CSV file that Apple's Passwords app
exports, and the older export of Safari's password settings, and turns every
account into a secret and its verification code into a one-time password of
the same name.

Only the command line has an importer for Apple's export. The Android app reads
the imported secrets afterwards, from a store file once the phone is one of its
recipients (see [Existing store
files](../clients/android/everyday-use.md#existing-store-files)) or from a store
on a server where the phone is an approved device.

## Before you start

The import needs a pasejo store that you can decrypt and encrypt:

1. [Add a store](../clients/cli/how-to-add-store.md).
2. [Add your identity](../clients/cli/how-to-add-identity.md) to it.
3. [Add a recipient](../clients/cli/how-to-add-recipient.md) for everybody who
   should read the secrets, yourself included.

## Exporting from the Passwords app

Apple describes the export on a Mac in
[Export passwords in Passwords on Mac](https://support.apple.com/guide/passwords/export-passwords-mchl35b12625/mac):

1. Choose File › Export All Passwords to File.
2. Click "Export Passwords".
3. Choose where to save the file, then click "Save".

Apple notes that exported passwords are not encrypted and visible to anyone
with access to the file, and that Wi-Fi passwords, passwords shared with a group
you did not create and access to Sign in with Apple accounts cannot be
exported.

## Importing the file

```console
$ pasejo import apple-csv Passwords.csv
Secrets imported: 2
$ pasejo secret list
example.com (alice)
mail.example.org (alice@example.org)
$ pasejo secret show "example.com (alice)"
hunter2
login: alice
uri: https://example.com/
Recovery codes are in the safe
```

Pass `-` instead of a file name to read standard input. Delete the export once
the import is done, for example with `shred --remove Passwords.csv`.

The import reads the whole file and checks every account before it opens the
store, so a refused import changes nothing. Errors name the lines of the
offending accounts. The store's pull hooks run before the import and its push
hooks after it.

## Imported secrets

Each account becomes one secret named after its title, such as
`example.com (alice)`, with the password on the first line, then `login:` and
`uri:` lines for the username and the URL, then the notes. `--username-key` and
`--uri-key` choose other field names than `login` and `uri`. Accounts that share
a title are named `<title>/<username>`, and a name still taken after that gets
`-2`, `-3` and so on in the order of the file. Rename a secret afterwards with
`pasejo secret move`.

The file has the header `Title,URL,Username,Password,Notes,OTPAuth`; exports of
older Safari versions have only `Title,Url,Username,Password`, and the import
reads both. Apple does not document these columns.

## Verification codes

The `OTPAuth` column holds the `otpauth://` URL of an account's verification
code, which becomes a one-time password of the same name as the secret:

```console
$ pasejo otp list
example.com (alice)
```

A value that is not a valid `otpauth://` URL refuses the import and names the
accounts.

## Secrets that already exist

A secret or one-time password of the same name in the store refuses the whole
import. `--skip-existing` keeps the existing secrets and imports the other
accounts; `--force` overwrites them.

## What stays behind

- Passkeys, which the CSV file does not contain.
- What Apple does not export: Wi-Fi passwords, passwords shared with a group
  you did not create, and Sign in with Apple accounts.

The [command reference](../commands/pasejo-cmd-import.md#apple-passwords)
describes every option.
