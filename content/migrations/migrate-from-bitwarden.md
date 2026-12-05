---
title: "Migrate from Bitwarden"
description: "Export a Bitwarden vault as unencrypted JSON and import its logins, TOTP secrets and custom fields with pasejo import bitwarden."
weight: 4
---

`pasejo import bitwarden` reads the unencrypted JSON file that Bitwarden's vault
export writes and turns every login into a secret, its TOTP into a one-time
password of the same name, and its custom fields into fields of the secret.

Only the command line imports a Bitwarden export. The Android app reads the
imported secrets afterwards, from a store file once the phone is one of its
recipients (see [Existing store
files](../clients/android/everyday-use.md#existing-store-files)) or from a store
on a server where the phone is an approved device.

## Before you start

The import needs a pasejo store that you can decrypt and encrypt:

1. [Add a store](../clients/cli/how-to-add-store.md).
2. [Add your identity](../clients/cli/how-to-add-identity.md) to it.
3. [Add a recipient](../clients/cli/how-to-add-recipient.md) for everybody who
   should read the secrets, yourself included.

## Exporting from Bitwarden

Bitwarden's [export instructions](https://bitwarden.com/help/export-your-data/)
cover every client. In the web app:

1. Open Settings › Export.
2. Choose "My vault" under "Export from", or the organization to export.
3. Choose the file format ".json". The encrypted format, whether account
   restricted or password protected, cannot be read by pasejo.
4. Select "Export" and confirm with your master password.

The file holds every password unencrypted. Bitwarden advises to delete it
immediately after use; keep it out of synced folders and mail until then.

## Importing the file

```console
$ pasejo import bitwarden bitwarden_export.json
Secrets imported: 2
Warning: these items are not logins and were left out: Wi-Fi
Warning: these logins have no password and were left out: forum.example.net
$ pasejo secret list
Work/Mail
example.com
```

Pass `-` instead of a file name to read standard input. Delete the export once
the import is done:

```shell
shred --remove bitwarden_export.json
```

`shred` overwrites the file before deleting it. Its manual cautions that this
relies on the file system and the disk overwriting data in place, which many
do not, and that backups may still hold a copy; an encrypted disk keeps such
remains unreadable.

The import reads the whole file and checks every login before it opens the
store, so a refused import changes nothing. The store's pull hooks run before
the import and its push hooks after it.

## Imported secrets

Each login becomes one secret with the password on the first line, then
`login:` and `uri:` lines for the username and the first URI, every further URI
on a line of its own, every custom field with a value as `<name>: <value>`, and
the notes:

```console
$ pasejo secret show example.com
hunter2
login: alice
uri: https://example.com/
https://www.example.com/
pin: 1234
Recovery codes are in the safe
```

`--username-key` and `--uri-key` choose other field names than `login` and
`uri`. A login in a folder is named `<folder>/<name>`, such as `Work/Mail`;
collections of an organization vault are not part of the name. Logins that
share a name are named `<name>/<username>`, and a name still taken after that
gets `-2`, `-3` and so on in the order of the file.

## One-time passwords

A login's TOTP becomes a one-time password of the same name as the secret:

```console
$ pasejo otp list
example.com
```

Bitwarden stores either an `otpauth://` URL, which is read as it is, or a bare
base32 secret, which is read with Bitwarden's defaults: SHA-1, six digits,
thirty seconds. Steam Guard codes (`steam://`) and any other value that is not
a valid `otpauth://` URL refuse the import and name the logins; remove their
TOTP in Bitwarden or export without them.

## Passkeys

A login's passkey is imported with it when it is a single ES256 passkey and the
store accepts passkeys. A store without a passkey setting accepts them while a
single person reads it; `pasejo passkey setting` shows the setting. Every
reader of a store can sign in with its passkeys, so the import warns when more
than one person reads it. A store that does not accept passkeys refuses an
import that carries one, and names the logins. Logins whose passkey pasejo cannot use are imported
without it and named in a warning.

## Secrets that already exist

A secret or one-time password of the same name in the store refuses the whole
import:

```console
$ pasejo import bitwarden bitwarden_export.json
Error: These secrets already exist: example.com, Work/Mail. Use --force to overwrite them or --skip-existing to keep them. Nothing was imported.
```

`--skip-existing` keeps the existing secrets and imports the other logins;
`--force` overwrites them.

## What stays behind

- Items that are not logins: secure notes, cards, identities, SSH keys and the
  other types. The import names them in a warning.
- Logins without a password and without a passkey, also named in a warning.
- Linked custom fields, which refer to the username or password, and custom
  fields without a value.
- Attachments, which the JSON export does not contain, the password history,
  URI match detection settings and favorites.
- Collections of an organization vault.

The [command reference](../commands/pasejo-cmd-import.md#bitwarden) describes
every option. To move a pasejo store to Bitwarden, see
[Migrate to Bitwarden](migrate-to-bitwarden.md).
