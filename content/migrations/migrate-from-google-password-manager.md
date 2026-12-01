---
title: "Migrate from Google Password Manager"
description: "Move the passwords of Google Password Manager into a store file with the Android app, and write a store file back in Google's CSV format."
weight: 5
---

The [Android app](../clients/android.md) imports the CSV file that Google
Password Manager exports into a [store file](../clients/android.md#store-files)
on the phone, and writes a store file as a CSV file in Google's format for the
way back. Both work only with store files; stores on a pasejo server are offered
for neither.

> The move from Google Password Manager is not part of pasejo-android release
> 2026.12.1070357, the latest release at the time of writing. It arrives with a
> later release.

## Starting the import

On a phone with no store file that is not signed in to a server, the welcome
screen offers "Move from Google Password Manager". It creates a new store file
with the phone as its only recipient and then opens the import. Once stores
exist, the menu in the top bar of the stores screen holds "Import from Google
Password Manager" and "Export for Google Password Manager".

## Exporting from Google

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

## Preview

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

## Imported secrets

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
app's [autofill](../clients/android.md#filling-logins) matches apps by. A hash
that does not decode to a SHA-256 digest keeps the address as Google wrote it.

## Saving the import

The import is saved like any other edit in the app. When the store file changed
elsewhere, the app merges three ways; when the same entries changed on both
sides, it names the conflicting entries and writes nothing. You can then save
again, or discard the phone's unsaved changes, the import with them, which
reopens the store from its file and shows the preview again.

After the save, the app names how many logins are in the store file, how many
secrets of the same name stayed as they were, and how many entries were not
imported.

## Deleting the exported file

The app then asks whether to delete the exported file, which still holds every
password unencrypted. "Delete the exported file" removes it through the app that
provides the file; when that app refuses, the reason is shown and the file stays.
"Keep the file" leaves it on the phone, and the next screen reminds you to delete
it once you no longer need it.

## Filling with pasejo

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

## Exporting for Google Password Manager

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
