---
title: "Migrate to Bitwarden"
description: "Export a store as Bitwarden JSON with pasejo export bitwarden, including its TOTP secrets, and import it into Bitwarden."
weight: 9
---

`pasejo export bitwarden` writes a store as the unencrypted JSON file that
Bitwarden imports, with every secret as a login and its TOTP secret attached.
`pasejo import bitwarden` reads the same file back, see
[Migrate from Bitwarden](migrate-from-bitwarden.md).

Only the command line writes the Bitwarden format. The Android app exports store
files in Google Password Manager's format; see [Migrate to Google Password
Manager](migrate-to-google-password-manager.md).

## Exporting the store

Write the export with `--out`, which creates the file readable by you alone
(mode `0600` on Unix). Redirecting standard output (`> backup.json`) creates the
file with your default umask, often readable by others:

```console
$ pasejo export bitwarden --out bitwarden.json
Warning: the export contains every secret in plaintext.
Warning: these one-time passwords have no secret of the same name and are not part of the export: github
Wrote the export to 'bitwarden.json'
```

`--store` selects another store than the default one, and `--pretty` indents
the JSON. Without further options the file is in the format of an individual
vault. To import it into an organization, pass the organization's ID, and
optionally an existing collection:

```shell
pasejo export bitwarden --out bitwarden.json --organization-id <organization ID>
pasejo export bitwarden --out bitwarden.json --organization-id <organization ID> \
    --collection-id <collection ID> --collection-name <collection name>
```

## Exported logins

Each secret becomes one login named after the secret. In the format of an
individual vault, a secret below a directory, such as `Work/Mail`, is put into
a folder named after the part of its name before the last `/` (`Work`) and
keeps its full name. In the organization format, every login goes into one
collection with the ID of `--collection-id` (else a new ID) and the name of
`--collection-name` (by default `pasejo`). The first line of the secret
is the password. The first field of `--username-keys` (default
`login email username`) and of `--uri-keys` (default `uri url link site`)
becomes the username and the URI; when a secret has several username fields,
the others become custom fields. Every other `key: value` line becomes a custom
field, and the remaining lines become the notes. When a secret repeats a key,
the last value wins and the earlier ones are not exported. The browser policy
fields `pasejo-fill` and `pasejo-confirm` are exported as custom fields, which
Bitwarden does not interpret.

```console
$ pasejo secret show example.com
hunter2
login: alice
uri: https://example.com/
https://www.example.com/
pin: 1234
Recovery codes are in the safe
```

becomes this login, here with the `--pretty` output shortened to the parts
besides the password, which goes into `login.password`:

```json
{
  "name": "example.com",
  "notes": "https://www.example.com/\nRecovery codes are in the safe",
  "fields": [{"name": "pin", "value": "1234", "type": 0}],
  "login": {
    "username": "alice",
    "uris": [{"match": null, "uri": "https://example.com/"}],
    "totp": "otpauth://totp/example.com?secret=JBSWY3DPEHPK3PXP&algorithm=SHA1&digits=6&period=30"
  },
  "type": 1
}
```

## One-time passwords and passkeys

A TOTP entry with the same name as a secret becomes that login's `totp` value,
an `otpauth://` URL with the secret, algorithm, digits and period. Bitwarden
cannot store HOTP entries, and a one-time password without a secret of the same
name has no login to attach to; both are left out and named in a warning, as
`github` above. Rename such an entry with `pasejo otp move` to pair it with its
secret before exporting, and move HOTP entries to an authenticator that supports
them.

Passkeys are left out unless you pass `--passkeys`, which exports them,
private keys included, with the logins of the same name.

## Importing into Bitwarden

Bitwarden's [import instructions](https://bitwarden.com/help/import-data/)
cover every client. In the web app, select Import in the All items view, choose the vault, the file format
"Bitwarden (json)" and the file, then select Import.

Delete the export afterwards, for example with `shred --remove bitwarden.json`.

The [command reference](../commands/pasejo-cmd-export.md#bitwarden) describes
every option.
