---
title: "Autofill"
description: "Fill logins in apps and browsers from pasejo stores on Android, and save logins typed into them."
weight: 2
---

The app fills logins in apps and browsers and saves logins typed into them.
Both work only while pasejo is the phone's autofill service, and in Chrome only
while Chrome hands its forms to that service. The app checks both and shows
what is missing.

## Autofill status

The stores screen asks for one step at a time, in a card with a button, and the
["This phone" screen](everyday-use.md#this-phone-screen) shows the whole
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

## Filling logins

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
  [browser extension](../browser-extension/everyday-use.md#filling-a-credential). A server's
  store matches through the URL and username fields its settings name.
- A page the browser reports on `http`, or on any scheme other than `https`,
  gets only entries whose URL field is stored for `http://`, as in the browser
  extension's [Sites served over http](../browser-extension/everyday-use.md#sites-served-over-http):
  a URL field stored for `https://` or without a scheme and a match through the
  entry's name are refused there. When the browser reports a domain without a
  scheme, the site is matched by its host alone, with no scheme check.
  Apps are matched through their associations and are not affected.
- The chosen credential is released only when its secret still matches the
  request.
- A form whose fields come from frames of different domains, or from one
  domain on different schemes, gets no entry.

## Fill screen

The fill screen names what asks, "For *domain*" for a site or "For the app
*package*" for an app, and lists the matching entries with their username and
store. Entries with a URL field naming the requested host itself come first.

- When nothing matches, the screen says "No entry matches." When a stored domain
  resembles the requested one, it warns above that line: "Warning: entries exist
  for similar domains (*domains*). This may be a phishing site." The look-alike
  rules are those of the
  [browser extension](../browser-extension/everyday-use.md#filling-a-credential), and the
  warning appears only when no store has a match.
- A secret with a `pasejo-confirm` field asks before it is filled: "Fill this
  entry?" with "*name* asks to be confirmed before it is filled." and the site
  or app. **Fill** fills it, cancelling fills nothing. A secret with
  `pasejo-fill: never` never appears, and one with `pasejo-fill: exact-host`
  appears only for the exact host of one of its URL fields, as in the
  [browser extension](../browser-extension/everyday-use.md#filling-a-credential).
- While a server's stores are open from the offline copy, or did not open, the
  screen says so above the list.

A fill puts the username, the password and a one-time code into the fields the
form has for them, leaving out values the entry lacks. When the form has no
field for any value of the chosen entry, nothing is filled and the screen says
"The entry has no value for the fields of this form." A form whose site or app
pasejo cannot tell gets "pasejo cannot tell which site or app this form belongs
to."

## App associations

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

## One-time codes in autofill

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

## Saving logins

The app saves a login typed into a form with a password field as a secret in a
[store file](_index.md#store-files) on the phone or in a
[server's store](_index.md#changes-to-a-servers-stores).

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
[`file_stores_allowed`](../../organizations/policies.md) policy locks, because the
app does not open it. A server's stores are left out while they are open from
the offline copy, and a store whose server refused a change for a missing grant
is left out until the next lock. Without any store file or server, the app asks
you to open or create a store file, or to connect to a pasejo server, first.

A new secret holds the password on its first line and these fields after it:

| Field | Value |
|---|---|
| `username` | The typed username; left out when the form had none. |
| `url` | `https://<domain>` in a browser from the list of privileged browsers, or `http://<domain>` when the browser reports the page on a scheme other than `https`, so the page finds the login again; `androidapp://<package>` in any other app. |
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
[change](_index.md#changes-to-a-servers-stores) in the app is. When another device
created or changed the secret meanwhile, nothing is written: the app reads the
secret again, says so, and asks before changing it when you save again. When the
store's keys were rotated since the unlock, the app opens the stores again and
keeps the save screen; saving again writes the login.

The typed password reaches the save screen through the app's memory, never
through an intent that Android keeps. Only the most recent login waits there,
and none once the app's process ends.
