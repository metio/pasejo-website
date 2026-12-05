---
title: "Migrate to Google Password Manager"
description: "Write a store as the CSV file Google Password Manager imports, with pasejo export google-csv or the Android app."
weight: 10
---

`pasejo export google-csv` writes a store as the CSV file that Google Password
Manager imports, and that `pasejo import google-csv` reads back. The
[Android app](../clients/android/_index.md) writes the same format for a store file on
the phone.

## Exporting with the command line

`pasejo export google-csv` writes a store as a CSV file with the header
`name,url,username,password,note`. Write it with `--out`, which creates the file
readable by you alone (mode `0600` on Unix), rather than redirecting standard output:

```console
$ pasejo export google-csv --out passwords.csv
Warning: the export contains every secret in plaintext.
Warning: these secrets have no URL, and Google Password Manager skips such rows when it imports the file: notes/no-url
Warning: Google Password Manager cannot store one-time passwords, so these are not part of the export: example.com, github
Wrote the export to 'passwords.csv'
```

The name column holds the secret name and the password column its first line.
The username and URL columns hold the first field of `--username-keys`
(default `login email username`) and `--uri-keys` (default
`uri url link site`) that the secret has. Every other field goes into the note
as a `key: value` line, followed by the secret's remaining lines.

Import the file at passwords.google.com under Settings › Import › Select File,
as Google describes in
[Import passwords to your Google Account](https://support.google.com/accounts/answer/10500247),
and delete it afterwards. The file leaves out

- one-time passwords, which the format has no column for; the warning names
  them, so you can move them to an authenticator by hand,
- secrets without a password, which have no row.

Secrets without a URL are in the file, and Google Password Manager skips them
when it imports it.

Google's page lists further limits of its import, such as the number of
passwords one import takes.

`pasejo import google-csv` reads the file back. A secret written as a password,
`login:` and `uri:` fields and further lines comes back unchanged, except that
its other fields move ahead of its free text, in the order of their keys.

## Exporting with the Android app

"Export for Google Password Manager" writes one store file as a CSV file that
Google Password Manager and other password managers import. Choose the store
file, then the place to save the file, which is suggested as `<store>.csv`. The
file holds every password unencrypted; save it where nobody else can read it,
import it at passwords.google.com under Settings › Import passwords, and delete
it afterwards.

The file has the header `name,url,username,password,note` and one row per
secret. The username is the first `username`, `user`, `login` or `email` field
of the secret, the address the first `uri`, `url`, `link` or `site` field, and
every other field and line goes into the note. After writing, the app names what
the file does not carry:

- Secrets without an address. They are in the file, and Google Password Manager
  skips them when it imports it.
- Secrets without a password, which have no row.
- One-time passwords, which the format has no column for.

Two policies stop the export:

- The organization's [`export_allowed`](../organizations/policies.md#policy-keys)
  policy, while the phone is signed in to an organization whose policy sets it
  to `false`.
- The managed configuration key `export_allowed` set to `false`, which a device
  policy controller sets. The app then says that the phone's management forbids
  exports.
