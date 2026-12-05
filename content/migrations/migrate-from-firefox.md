---
title: "Migrate from Firefox"
description: "Export the passwords Firefox saved as CSV and import them with pasejo import firefox-csv."
weight: 6
---

`pasejo import firefox-csv` reads the CSV file that Firefox's password manager
exports and turns every saved login into a secret named after its website.

Only the command line has an importer for Firefox's export. The Android app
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

## Exporting from Firefox

Mozilla describes the export in
[Export login data from Firefox](https://support.mozilla.org/kb/export-login-data-firefox).
In short:

1. Open `about:logins` in Firefox.
2. Open the menu of the page and choose "Export Passwords…".
3. Confirm "Continue with export". Firefox warns that the passwords are saved
   to a file with readable text, and may ask for your system password.
4. Save the file, which Firefox suggests as `passwords.csv`.

## Importing the file

```console
$ pasejo import firefox-csv passwords.csv
Secrets imported: 3
$ pasejo secret list
example.com/alice
example.com/bob
forum.example.net
$ pasejo secret show forum.example.net
s3cret
login: alice
uri: https://forum.example.net
```

Pass `-` instead of a file name to read standard input. Delete the export once
the import is done, for example with `shred --remove passwords.csv`.

The import reads the whole file and checks every login before it opens the
store, so a refused import changes nothing. Errors name the lines of the
offending logins. The store's pull hooks run before the import and its push
hooks after it.

## Imported secrets

A Firefox login has no name of its own, so each secret is named after the host
of its URL. Logins on one host are told apart by their username
(`example.com/alice`, `example.com/bob`), and a name still taken after that gets
`-2`, `-3` and so on in the order of the file. The secret holds the password on
the first line, then `login:` and `uri:` lines for the username and the URL.
`--username-key` and `--uri-key` choose other field names than `login` and
`uri`.

The import is refused, naming the lines, when a login has an empty password or
a line break in its URL, username or password.

## Secrets that already exist

A secret or one-time password of the same name in the store refuses the whole
import. `--skip-existing` keeps the existing secrets and imports the other
logins; `--force` overwrites them.

## What stays behind

- The row of the Firefox account signed in to the browser
  (`chrome://FirefoxAccounts`), which holds a browser session and no website
  login.
- The `httpRealm`, `formActionOrigin`, `guid` and time stamp columns.

The [command reference](../commands/pasejo-cmd-import.md#firefox) describes
every option.
