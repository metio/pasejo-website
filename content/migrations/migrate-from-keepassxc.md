---
title: "Migrate from KeePassXC"
description: "Export a KeePassXC database as CSV and import its entries, groups and TOTP settings with pasejo import keepassxc-csv."
weight: 5
---

`pasejo import keepassxc-csv` reads the CSV file that KeePassXC exports and
turns every entry into a secret named after its group and title, and its TOTP
settings into a one-time password of the same name.

Only the command line has an importer for KeePassXC's export. The Android app
reads the imported secrets afterwards, from a store file once the phone is one
of its recipients (see [Existing store
files](../clients/android/everyday-use.md#existing-store-files)) or from a store
on a server where the phone is an approved device.

## Before you start

The import needs a pasejo store that you can decrypt and encrypt:

1. [Add a store](../clients/cli/how-to-add-store.md).
2. [Add your identity](../clients/cli/how-to-add-identity.md) to it.
3. [Add a recipient](../clients/cli/how-to-add-recipient.md) for everybody who
   should read the secrets, yourself included.

## Exporting from KeePassXC

Open the database in KeePassXC and choose Database › Export › CSV File…, then
the place to save the file. The
[KeePassXC user guide](https://keepassxc.org/docs/KeePassXC_UserGuide)
warns that the export stores every password unencrypted and advises against
keeping it for long.

## Importing the file

```console
$ pasejo import keepassxc-csv database.csv
Secrets imported: 2
$ pasejo secret list
Work/Mail
example.com
$ pasejo secret show Work/Mail
s3cret
login: alice@example.org
uri: https://mail.example.org/
```

Pass `-` instead of a file name to read standard input. Delete the export once
the import is done, for example with `shred --remove database.csv`.

The import reads the whole file and checks every entry before it opens the
store, so a refused import changes nothing. Errors name the lines of the
offending entries. The store's pull hooks run before the import and its push
hooks after it.

## Imported secrets

Each entry becomes one secret named after its title below its group, without
the root group every entry shares: the entry `Mail` in the group `Root/Work`
becomes `Work/Mail`, and an entry of the root group keeps its title. An entry
without a title is named after the host of its URL. The secret holds the
password on the first line, then `login:` and `uri:` lines for the username and
the URL, then the notes. `--username-key` and `--uri-key` choose other field
names than `login` and `uri`. Entries that share a name are named
`<name>/<username>`, and a name still taken after that gets `-2`, `-3` and so
on in the order of the file.

The import is refused, naming the lines, when an entry has an empty password,
a line break in its title, URL, username or password, or neither a title nor a
URL with a host.

## One-time passwords

KeePassXC writes an entry's TOTP settings as an `otpauth://` URL, which becomes
a one-time password of the same name as the secret:

```console
$ pasejo otp list
example.com
```

A TOTP with an `encoder`, such as Steam Guard's `encoder=steam`, generates codes
pasejo cannot produce and refuses the import:

```console
$ pasejo import keepassxc-csv database.csv
Error: These secrets have a one-time password that is not a valid otpauth URL: Steam. Nothing was imported.
```

## Secrets that already exist

A secret or one-time password of the same name in the store refuses the whole
import. `--skip-existing` keeps the existing secrets and imports the other
entries; `--force` overwrites them.

## What stays behind

KeePassXC's CSV export carries the group, title, username, password, URL, notes
and TOTP of each entry. According to the user guide it does not carry
attachments, advanced attributes, Auto-Type settings or custom icons, so these
stay in the database. The import also ignores the icon and the two time stamps
the file holds.

The [command reference](../commands/pasejo-cmd-import.md#keepassxc) describes
every option.
