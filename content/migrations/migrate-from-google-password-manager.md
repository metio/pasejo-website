---
title: "Migrate from Google Password Manager"
description: "Export the passwords of Google Password Manager as CSV and import them with pasejo import google-csv or the Android app, and write a store back in Google's CSV format."
weight: 8
---

Google Password Manager exports its passwords as a CSV file. On a computer,
`pasejo import google-csv` imports that file into any store, and
`pasejo export google-csv` writes a store back in the same format. On a phone,
the [Android app](../clients/android/_index.md) does both for
[store files](../clients/android/_index.md#store-files).

## Exporting from Google

Google describes the export in Chrome in
[Import or export passwords with Chrome](https://support.google.com/chrome/answer/13068232):

1. Open Chrome, select More › Passwords and autofill › Google Password
   Manager, then Settings.
2. Under "Export passwords", select "Download file".

The file holds every password unencrypted. Google's own import advice applies
to it as well: anyone who uses the device can open a password file that is not
deleted.

## Importing with the command line

The import needs a pasejo store that you can decrypt and encrypt: [add a
store](../clients/cli/how-to-add-store.md), [your
identity](../clients/cli/how-to-add-identity.md) and [a
recipient](../clients/cli/how-to-add-recipient.md) for everybody who should
read the secrets. Then import the file:

```console
$ pasejo import google-csv passwords.csv
Secrets imported: 3
$ pasejo secret list
example.com/alice
example.com/bob
mail.example.org
$ pasejo secret show example.com/alice
hunter2
login: alice
uri: https://example.com/
Recovery codes are in the safe
```

Pass `-` instead of a file name to read standard input. Delete the export once
the import is done, for example with `shred --remove passwords.csv`.

Each row becomes one secret with the password on the first line, then `login:`
and `uri:` lines for the username and the URL, then the note. `--username-key`
and `--uri-key` choose other field names than `login` and `uri`. A secret is
named after the row's `name` column, or after the host of its URL when the name
is empty. Google writes one row per account and website, so several accounts on
one site share a name; those rows are named `<name>/<username>`, as for
`example.com` above, and a name still taken after that gets `-2`, `-3` and so on
in the order of the file. Rows for Android apps keep their `android://` URL as
it is.

The import reads the whole file and checks every row before it opens the
store, so a refused import changes nothing. It is refused, naming the lines,
when a required column is missing or appears twice, a row has an empty
password, a row has a line break in its name, URL, username or password, or a
row has neither a name nor a URL with a host. The store's pull hooks run before
the import and its push hooks after it.

A secret or one-time password of the same name in the store refuses the whole
import:

```console
$ pasejo import google-csv passwords.csv
Error: These secrets already exist: example.com/alice, example.com/bob, mail.example.org. Use --force to overwrite them or --skip-existing to keep them. Nothing was imported.
$ pasejo import google-csv --skip-existing passwords.csv
These secrets already exist and were kept: example.com/alice, example.com/bob, mail.example.org
Secrets imported: 0
```

`--force` overwrites the existing secrets instead. Google's export holds
passwords only: passkeys, payment methods and addresses stay in the Google
account, and the file carries no one-time passwords.

## Importing with the Android app

### Starting the import

On a phone with no store file that is not signed in to a server, the welcome
screen offers "Move from Google Password Manager". It creates a new store file
with the phone as its only recipient and then opens the import. Once stores
exist, the menu in the top bar of the stores screen holds "Import from Google
Password Manager" and "Export for Google Password Manager".

### Steps on Google's side

The import screen lists the steps on Google's side:

1. Open Google Password Manager, in Chrome under Settings › Google Password
   Manager, or in the phone's settings under Google › Autofill › Google Password
   Manager.
2. Open its settings, choose "Export passwords", confirm with the screen lock and
   save the file.
3. Choose that file in pasejo through the system's file picker.

The exported file holds every password unencrypted. pasejo reads it on the
phone, keeps its bytes in memory only until the import is written or the screen
closes, and keeps no lasting access to the file.

pasejo refuses a file that is not CSV in UTF-8, a file without a URL, username
or password column, and a file that names a column twice. Columns are found by
their header, compared after trimming and lowercasing, and these names are
accepted: `url`, `website`, `origin`, `hostname` or `login_uri` for the
address, `username`, `user`, `login`, `account` or `login_username` for the
username, `password` or `login_password` for the password, and `note`, `notes`,
`comment` or `comments` for the note. The `name` column, which Google writes,
names the secret.

### Preview

Before anything is written, the app shows what importing the file into the
chosen store file would do:

- The number of logins to import, and how many of them sign in to apps.
- Shared names: entries whose name another entry has as well. Such an entry with
  a username is saved as `<name>/<username>`; a name still taken gets `-2`,
  `-3` and so on, in the order of the file.
- Secrets of the same name that the store file holds already. They stay as they
  are and the matching logins are left out, unless you switch on "Replace the
  stored secrets with the imported logins".
- Entries that are not imported, with their line in the file and the reason: an
  empty password, a line break in the name, password, username or address, or
  neither a name nor an address with a host.

Google's export holds passwords only. Passkeys, payment methods and addresses
stay in the Google account. Notes are kept below each login.

The store files to import into are those this phone can write: a store file
listing a recipient the phone cannot encrypt to is not offered. Without such a
store file, the app asks you to create or add one first.

### Imported secrets

A secret is named after the entry's name, or after the host of its address when
the name is empty. Its first line holds the password, followed by these lines:

| Line | Value |
|---|---|
| `username: <username>` | Left out when the entry has no username. |
| `url: <address>` | Left out when the entry has no address. |
| `android-cert: <fingerprint>` | For an app login only, see below. |
| Note | Each line of Google's note, as written. |

Google writes an app login with the address
`android://<certificate hash>@<package>/`. The import turns it into
`url: androidapp://<package>` and an `android-cert` field holding the
certificate's SHA-256 fingerprint, spelled `AB:CD:…`, which are the fields the
app's [autofill](../clients/android/autofill.md#filling-logins) matches apps by. A hash
that does not decode to a SHA-256 digest keeps the address as Google wrote it.

### Saving the import

The import is saved like any other edit in the app. When the store file changed
elsewhere, the app merges three ways; when the same entries changed on both
sides, it names the conflicting entries and writes nothing. You can then save
again, or discard the phone's unsaved changes, the import with them, which
reopens the store from its file and shows the preview again.

After the save, the app names how many logins are in the store file, how many
secrets of the same name stayed as they were, and how many entries were not
imported.

### Deleting the exported file

The app then asks whether to delete the exported file, which still holds every
password unencrypted. "Delete the exported file" removes it through the app that
provides the file; when that app refuses, the reason is shown and the file stays.
"Keep the file" leaves it on the phone, and the next screen reminds you to delete
it once you no longer need it.

### Filling with pasejo

The last screen offers three settings, so that pasejo fills the imported logins
instead of Google Password Manager:

- "Use pasejo for autofill", shown while the phone has no autofill service set,
  opens Android's dialog that makes pasejo the autofill service.
- "Open passwords settings" opens the system's Passwords & passkeys settings on
  Android 14 and later, and the autofill service setting on Android 13. Google
  Password Manager may still offer passwords there as an additional service;
  switch it off, so that pasejo's logins show alone.
- "Open Chrome's settings" opens Chrome's autofill settings. Chrome fills with
  Google Password Manager until "Autofill using another service" is chosen under
  Passwords & autofill › Autofill services; restart Chrome afterwards. The
  app offers the browsers that answer the same request in a chooser when
  Chrome's stable channel is not installed.

When the phone lacks one of these settings, the app says so, and the setting has
to be changed in the system's settings.

## Going back to Google Password Manager

`pasejo export google-csv` and the Android app write a store in the CSV format
Google Password Manager imports; see
[Migrate to Google Password Manager](migrate-to-google-password-manager.md).
