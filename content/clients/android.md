---
title: "Android app"
description: "Read the stores of a pasejo server and edit store files on Android, with autofill in apps and browsers and saving typed logins."
weight: 1
---

The Android app opens the stores of a [pasejo server](../self-hosting/server.md)
and the store files of the pasejo CLI. It lists stores and entries, reveals
secrets, shows TOTP codes, and fills logins in apps and browsers through
Android's autofill framework. Logins typed into apps and browsers can be
[saved](#saving-logins) into store files and into a server's stores. The
interface is translated into the same eight
languages as the CLI. Everyday tasks, from the first run and the server set-up
to recipients, one-time codes and removing the device, are described under
[Stores on Android](android-stores.md).

The app needs Android 13 (API 33) or later and a secure lock screen. Its source is
[github.com/metio/pasejo-android](https://github.com/metio/pasejo-android).

## Install

Each release publishes the APK on the
[releases page](https://github.com/metio/pasejo-android/releases) with a
`SHA256SUMS` file signed with cosign keyless and a Sigstore bundle next to it.
Releases carry calendar versions with the time of day, such as
`2026.11.29011503`. The APK is signed by the certificate with SHA-256
`ff117c4cada7bdb1c000989519c95e3e2d0f0611520302495615346052d8a3ed`; compare it
with the output of:

```shell
apksigner verify --print-certs pasejo-<version>.apk
```

## Stores on a server

For a server, the app [signs in](android-stores.md#sign-in) through the system
browser and enrolls the phone as a device that an admin of the organization
[approves](android-stores.md#approval-wait). The app
[changes the secrets](#changes-to-a-servers-stores) of a server's stores. It does
not approve other devices; approvers do that with the CLI or the
[console](console.md).

- Secret values are fetched per reveal, so the server records every read.
- The app verifies every log, index and object against keys pinned on first use,
  the organization fingerprint and the server's checkpoint key, so a server that
  withholds, swaps or rolls back data is detected.
- Offline reads work only in organizations that allow them
  (`pasejo org settings --offline-reads true`). The phone then keeps each value it
  fetched encrypted to its own age key, and reports reads from that copy on the
  next online unlock.

### Changes to a server's stores

The app adds, edits, renames and removes secrets in a server's store, each change
a commit of its own that the server holds once the app shows it. Nothing waits on
the phone to be saved, so the store offers no retry and has no recipients. A
change needs a `writer` or `admin` grant on the store (see
[Roles](../organizations/members.md#roles)) and a reachable server.

Every change builds on the store's index as the phone last fetched it. When
another device committed since, the change is applied again on the newer index,
at most three times, unless that device changed, created or removed a secret
the change touches. The app reads a secret again before every edit, so an older read cannot
hide a change made in between. When another device changed the secret, nothing is
written: the form shows the secret's current value and says that nothing was
saved, or closes when the secret was removed.

The app does not know the person's grant before the first change. A store shows
as writable until a change is refused for a missing grant; the store then says that the organization grants read access only, and offers no
changes until the next lock. The app refuses changes, and says why, in these
cases as well:

- The stores are open from the offline copy, because the server cannot be
  reached. Changes need the server.
- The store's keys were rotated since the unlock. The app opens the stores again
  and keeps the form; saving again writes the change.
- The phone runs a release older than the organization's
  [`min_client_version`](../organizations/policies.md#policy-keys).
- The organization's plan refuses the request: its limit is reached, its
  subscription lapsed and its stores can only be read, or it is disabled.
- The store kept changing on other devices while the change was retried, or the
  server refused the change as too large.

Renaming a secret leaves a one-time password of the same name under the old
name, in a server's store as in a store file. Autofill attaches a code only to
the login of the same name, so the rename dialog says that the code no longer
comes with the renamed login.

## Store files

A store file needs no server. Add the phone's age recipient to a store with the
CLI:

```shell
pasejo recipient add --public-key <recipient of the phone> --name '<phone model>'
```

The app then opens the file through the system's file picker and keeps access to
it. The ["This phone" screen](android-stores.md#this-phone-screen), reached from
the top bar of the stores screen, shows the recipient with a short fingerprint, a
QR code and the command above.

In store files the app adds, edits, renames and removes secrets, generates
passwords under the same rules and defaults as `pasejo secret generate`, adds and
removes [recipients](android-stores.md#recipients), and advances
[HOTP counters](android-stores.md#one-time-codes). It writes the file back after
each change and merges three ways when the file changed elsewhere; conflicting
entries are named and nothing is written. It also creates new store files with
the phone as the only recipient.

A store file kept in a Git repository syncs over SSH with a deploy key the app
creates for that store. Set-up takes the repository's SSH address, branch and
file path, then the new deploy key, which you add to the repository with write
access, and then the SSH host key, whose SHA256 fingerprint you compare with the
one the Git host publishes. The store file must already exist on the branch.
Pushes that wait for a network, the background sync and changed host keys are
covered under [Git sync](android-stores.md#git-sync).

### Google Password Manager

The app imports the CSV file that Google Password Manager exports into a store
file, and writes a store file back as a CSV file in Google's format.
[Migrate from Google Password Manager](../migrations/migrate-from-google-password-manager.md)
describes both, including what the import leaves out.

## Keys and unlocking

- On phones whose key store supports Curve25519 (KeyMint 2), the signing key
  (Ed25519) and the age identity (X25519) are generated and used inside the
  trusted execution environment. Other phones seal both under key-store keys, the
  age identity under one that needs a biometric or the screen lock for every use.
  The app refuses to enroll when the key store keeps any of these keys in
  software, and keys are never backed up.
- Store keys stay in memory for five minutes after an unlock, or less when
  managed configuration says so, and are dropped when the screen turns off.
- Screens are excluded from screenshots and the recents list. Copied passwords
  are marked sensitive and cleared after 45 seconds, or sooner under
  [managed configuration](#policy-keys).

## Autofill

The app fills logins in apps and browsers and saves logins typed into them.
Both work only while pasejo is the phone's autofill service, and in Chrome only
while Chrome hands its forms to that service. The app checks both and shows
what is missing.

### Autofill status

The stores screen asks for one step at a time, in a card with a button, and the
["This phone" screen](android-stores.md#this-phone-screen) shows the whole
status under "Autofill". The phone's own setting comes first, because Chrome's
choice matters only once pasejo is the autofill service.

| Status | Text | Button |
|---|---|---|
| No autofill service | "pasejo is not your autofill service, so it cannot fill logins in apps and browsers." | **Use pasejo for autofill** |
| Another app is the service | "Another app is your autofill service, so pasejo cannot fill logins in apps and browsers." | **Use pasejo for autofill** |
| Autofill forbidden on the phone | "This phone does not allow autofill services, for example because your organization turned autofill off. pasejo cannot fill logins here." | None |
| pasejo is the service | "pasejo is this phone's autofill service." | None |

**Use pasejo for autofill** opens Android's choice of autofill service with
pasejo selected. Where the phone offers no such screen, it opens the passwords
and passkeys settings on Android 15 and later, or else the settings app. While
the phone forbids autofill services, the stores screen shows no card and "This
phone" says nothing about Chrome.

The app reads Chrome's setting from each installed and enabled Chrome channel:
stable (`com.android.chrome`), beta, dev and canary. Chrome 135 and later
answer that question; an older Chrome, or one that refuses or fails to answer,
counts as not saying. When the channels differ, the status names the channel
that needs a change first: one that fills from Google Password Manager comes
before one that does not say, which comes before one that forwards. The app
asks again whenever it returns to the front, so a change made in Chrome shows
without a restart of pasejo.

| Chrome | Text on "This phone" | Stores screen |
|---|---|---|
| Forwards its forms | "Chrome hands its forms to your autofill service." | No card |
| Fills from Google Password Manager | "Chrome fills with Google Password Manager until you change it: in Chrome's settings under Passwords & autofill › Autofill services, choose "Autofill using another service", then restart Chrome." | The same text in a card, once pasejo is the autofill service |
| Does not say | "Chrome does not say which service fills its forms. If Chrome offers no logins from pasejo, choose "Autofill using another service" in Chrome's settings under Passwords & autofill › Autofill services, then restart Chrome." | No card |
| Not installed | Nothing | No card |

**Open Chrome's settings**, next to the last two texts and in the stores screen's
card, opens the autofill settings of the channel the status names. When that
channel does not open them, the app offers "Choose a browser" among the
browsers that do. A phone where neither works says "This phone does not offer
these settings. Change them in the system's settings."

### Filling logins

On a login form, the app offers one entry, "Fill with pasejo". Choosing it opens
pasejo's fill screen, which unlocks the stores when they are locked, lists the
matching entries of every open store and fills the chosen one. A form counts as
a login form when it has a username, password or one-time-code field, so a form
that asks for nothing but a code gets the entry as well.

- The app trusts a web domain only when a browser from Google's list of
  privileged browsers reports it, matched by package name and signing
  certificate. Any other app is matched as an app, through its
  [associations](#app-associations).
- Entries match through their `uri`, `url`, `link` and `site` fields, and
  through their name, as in the
  [browser extension](browser-extension.md#filling-a-credential). A server's
  store matches through the URL and username fields its settings name.
- The chosen credential is released only when its secret still matches the
  request.
- A form whose fields come from frames of different domains gets no entry.

### Fill screen

The fill screen names what asks, "For *domain*" for a site or "For the app
*package*" for an app, and lists the matching entries with their username and
store. Entries with a URL field naming the requested host itself come first.

- When nothing matches, the screen says "No entry matches." When a stored domain
  resembles the requested one, it warns above that line: "Warning: entries exist
  for similar domains (*domains*). This may be a phishing site." The look-alike
  rules are those of the
  [browser extension](browser-extension.md#filling-a-credential), and the
  warning appears only when no store has a match.
- A secret with a `pasejo-confirm` field asks before it is filled: "Fill this
  entry?" with "*name* asks to be confirmed before it is filled." and the site
  or app. **Fill** fills it, cancelling fills nothing. A secret with
  `pasejo-fill: never` never appears, and one with `pasejo-fill: exact-host`
  appears only for the exact host of one of its URL fields, as in the
  [browser extension](browser-extension.md#filling-a-credential).
- While a server's stores are open from the offline copy, or did not open, the
  screen says so above the list.

A fill puts the username, the password and a one-time code into the fields the
form has for them, leaving out values the entry lacks. When the form has no
field for any value of the chosen entry, nothing is filled and the screen says
"The entry has no value for the fields of this form." A form whose site or app
pasejo cannot tell gets "pasejo cannot tell which site or app this form belongs
to."

### App associations

An app receives an entry in two ways:

- **Pinned certificate.** The entry's `url` names `androidapp://<package>` and an
  `android-cert` field holds the SHA-256 fingerprint of a certificate the app is
  signed with, written with or without colons. The package name alone is never
  enough.
- **Digital Asset Links.** A domain lets the app receive its credentials when
  `https://<domain>/.well-known/assetlinks.json` names the app's package and one
  of its signing certificates with the relation
  `delegate_permission/common.get_login_creds` or
  `delegate_permission/common.handle_all_urls`. The entries of that domain then
  match as they would for the site.

The app checks the statement files of these domains:

- the registrable domain the package name spells backwards, such as
  `example.com` for `com.example.mail`;
- the hosts of the other URL fields of every entry that names
  `androidapp://<package>`, at most eight per fill. An entry that names both the
  app and its site thus lets the app fill that site's entries once the site's
  statement file confirms the app, without a pinned certificate.

A statement names its exact host, so it does not cover subdomains. The file
must be served over HTTPS as `application/json`, without redirects, within 10
seconds and at most 256 KiB, and may include at most ten further files over the
same scheme. The app remembers each answer for an app and a domain for a day;
a fetch that fails is not remembered and counts as no association.

### One-time codes in autofill

A fill attaches a one-time code only when a URL field of the entry names the
requested host itself, or, for an app, when the entry is pinned to the app as
above. The code comes from the one-time password with the same name as the
secret. A match through the registrable domain or the entry's name fills the
username and password without a code.

| Store | TOTP | HOTP |
|---|---|---|
| Store file the phone can write | The current code comes with the credential. | The fill advances the counter and saves the file; the code reaches the form only once the file holds the advanced counter. |
| Store file the phone cannot write | The current code comes with the credential. | No code. |
| Server store | The current code comes with the credential. | No code; server stores fill no HOTP codes. |

The counter of a HOTP entry advances on every fill that admits a code, also when
the form has no field for it. For a store in a git repository, the code reaches
the form once the push that carries the advanced counter was accepted. When the
file changed elsewhere, the app merges it after one more authentication. The
fill leaves the code out when the save waits or fails, when the previous save is
not written yet, and when a merge brought in a higher counter from another
device. The username and password are filled all the same, and a form that asks
for nothing but the code says why: "pasejo fills no code here." followed by the
reason, such as "This code shows once its advanced counter is saved. The save is
waiting; ask again once it is written."

### Saving logins

The app saves a login typed into a form with a password field as a secret in a
[store file](#store-files) on the phone or in a
[server's store](#changes-to-a-servers-stores).

Android decides when to offer the save. pasejo asks it to offer one once every
field of the form has left the screen or the screen closes, because many apps
and sites submit a login without leaving the screen. Accepting the offer opens
pasejo's save screen, after an unlock when the stores are locked. The screen
shows the username and the address, suggests the site's domain or the app's
package name as the secret's name, and lists the stores to save into. For an
app, it also lists the SHA-256 fingerprint of each certificate the app is signed
with, which the secret will name. Nothing is written until you confirm.

The save screen offers only stores this phone can write. A store file that
lists a recipient the phone cannot encrypt to is left out, and so is a store
file that an organization's
[`file_stores_allowed`](../organizations/policies.md) policy locks, because the
app does not open it. A server's stores are left out while they are open from
the offline copy, and a store whose server refused a change for a missing grant
is left out until the next lock. Without any store file or server, the app asks
you to open or create a store file, or to connect to a pasejo server, first.

A new secret holds the password on its first line and these fields after it:

| Field | Value |
|---|---|
| `username` | The typed username; left out when the form had none. |
| `url` | `https://<domain>` in a browser from the list of privileged browsers, `androidapp://<package>` in any other app. |
| `android-cert` | For an app, the SHA-256 fingerprint of each certificate it is signed with, one field per certificate: spelled `AB:CD:…` in a store file, and as uppercase hex without colons in a server's store. |

These are the fields the [filling](#filling-logins) above reads, so a saved
login fills the same site, or the same app signed by the same certificates, and
no app that merely uses the same package name. A browser outside the list is
treated as an app: its secret names the browser's package, never the site it
showed. pasejo offers no save for a form without a password, for a password that
spans more than one line, or when it cannot tell which site or app the form
belongs to.

When the chosen store already holds a secret of that name, the app asks
before changing it. Changing it replaces the first line with the new password,
writes the new username into the first `username`, `user`, `login` or `email`
field (or adds a `username` field), and adds the `url` and `android-cert` fields
unless they are present already. Every other line stays as it was, including
notes, other fields and one-time password settings.

The save writes the file the way an edit in the app does. When the file changed
elsewhere, the app merges three ways; when the same entries changed on both
sides, it names the conflicting entries and writes nothing. You can then save
again, or discard the phone's unsaved changes, which reopens the store from its
file.

A save into a server's store is one commit, as a
[change](#changes-to-a-servers-stores) in the app is. When another device
created or changed the secret meanwhile, nothing is written: the app reads the
secret again, says so, and asks before changing it when you save again. When the
store's keys were rotated since the unlock, the app opens the stores again and
keeps the save screen; saving again writes the login.

The typed password reaches the save screen through the app's memory, never
through an intent that Android keeps. Only the most recent login waits there,
and none once the app's process ends.

## Managed configuration

A device policy controller configures the app through Android's managed
configuration. The app reads the keys when it starts and again whenever they
change while it runs. A key left unset leaves the choice to the person, or to
the organization's policy. A value of the wrong type is ignored, and so is a
number of seconds of zero or less.

### Set-up keys

| Key | Type | Effect |
|---|---|---|
| `server_url` | string | The `https` URL of the pasejo server. While the phone has neither a server nor a store file, the app opens on the set-up screen instead of the welcome screen. |
| `organization` | string | The identifier of the organization the phone joins. |
| `genesis_hash` | string | The organization fingerprint, pinned when the phone joins. |
| `checkpoint_key` | string | The server's checkpoint key, pinned when the phone joins. |

Each key that is set fills the matching field of the set-up screen, marks it as
set by your organization and locks it. Surrounding spaces are removed, and an
empty value counts as unset.

### Policy keys

The other keys restrict the app. Where a key shares its meaning with an
[organization policy](../organizations/policies.md#policy-keys), the app also
passes it to the organization's policy as the phone's
[device layer](../organizations/policies.md#policy-layers), so the strictest of
the organization's value, the server operator's and the phone's is in force for
a server's stores. The device layer stays on the phone: the server neither
receives nor enforces it. A value the organization's policy would not accept is
left out of the layer, which keeps the organization's value in force.

| Key | Type | Default | Effect |
|---|---|---|---|
| `max_unlock_seconds` | integer | unset | The longest the stores stay open after an unlock, store files included. The person chooses among 1, 5, 15 and 60 minutes, 5 by default; the app offers only the choices up to this value, or this value alone when it is below them, and never less than 10 seconds. Tightens the organization's `unlock_max_seconds`. |
| `allow_copy` | bool | `true` | When `false`, the app copies no password or code to the clipboard, from a store file or a server's store, and refuses to edit secrets, because the edit field lets its value be copied. Tightens the organization's `clipboard_allowed`. |
| `clipboard_clear_seconds` | integer | unset | Clears a copied value after this many seconds instead of the 45 seconds the app uses otherwise. A value below 5 counts as 5, and a value above 45 keeps the 45 seconds. Tightens the organization's `clipboard_clear_seconds`. |
| `export_allowed` | bool | `true` | When `false`, the app refuses to export store files for Google Password Manager and says that the phone's management forbids exports. Tightens the organization's `export_allowed`. The app exports no value of a server's stores. |
| `offline_reads` | bool | `true` | When `false`, the phone adds no value to its offline copy of a server's stores, does not open the copy it holds, and deletes it the next time it reaches the server. `true` allows the copy only where the organization's `offline_reads` setting allows it. |
| `key_protection` | choice: `any`, `verified`, `hardware` | `any` | The least protection the phone's device keys need before the app releases a value of a server's stores. Sealed keys meet `verified`, hardware-backed keys meet `hardware`; see [Key protection](../organizations/policies.md#key-protection). Tightens the organization's `key_protection`. |
| `min_client_version` | string, a release such as `2026.12.7` | unset | The oldest release that may release values of a server's stores. Tightens the organization's `min_client_version`. |

The keys `offline_reads`, `key_protection` and `min_client_version` govern a
server's stores only. A store file belongs to no organization, so the app applies
`max_unlock_seconds`, `allow_copy`, `clipboard_clear_seconds` and
`export_allowed` to it directly and ignores the rest. While the phone is signed
in to an organization, that organization's `file_stores_allowed` and
`export_allowed` hold for store files as well; see
[Store files locked by policy](android-stores.md#store-files-locked-by-policy).

The app compares `min_client_version` with the version of the pasejo core it is
built with, not with its own release number. A release sets the core's version
to the day of the release, `YYYY.M.D`. A build from source that skips this
step reports `1.0.0`, older than every release, so any `min_client_version`,
from managed configuration or from the organization, makes that build refuse
every value of the organization's stores and show that the organization
requires a newer release.
