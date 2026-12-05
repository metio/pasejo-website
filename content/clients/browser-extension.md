---
title: "Browser extension"
description: "Fill credentials from pasejo stores, local or on a pasejo server, into web forms in Firefox and Chromium-family browsers."
weight: 3
---

The browser extension fills credentials from your pasejo stores into web forms:
store files on your computer and stores on a pasejo server. It talks over native
messaging to `pasejo browser host`, a process of the CLI that decrypts the store
again for every request. Nothing is cached, the extension itself sends nothing over
the network, and it collects no data. Its source is
[github.com/metio/pasejo-web-extension](https://github.com/metio/pasejo-web-extension).

## Install

The extension is not listed in any add-on store and has no published release.
Build it from source; `package.sh` needs only a POSIX shell, the usual file utilities and
Info-ZIP `zip`:

```shell
git clone https://github.com/metio/pasejo-web-extension
cd pasejo-web-extension
./package.sh
```

The build writes `dist/firefox/` and `dist/chromium/`. Load one of them unpacked:

- Firefox: open `about:debugging#/runtime/this-firefox`, choose "Load Temporary
  Add-on" and pick `dist/firefox/manifest.json`.
- Chromium-family browsers: open `chrome://extensions`, enable developer mode,
  choose "Load unpacked" and pick `dist/chromium/`. Copy the extension ID the page
  shows; the next step needs it.

Then register the native-messaging host, so the browser may start
`pasejo browser host`:

```shell
# Firefox
pasejo browser install-manifest --browser firefox

# Chromium-family browsers, with the ID from the extensions page
pasejo browser install-manifest --browser chrome --extension-id <id>
```

The `--browser` names are `firefox`, `chrome`, `chromium`, `edge`, `brave`,
`vivaldi` and `opera`. Browsers start the host with a reduced environment, so pass
whatever pasejo needs to find its configuration with `--env`:

```shell
pasejo browser install-manifest --browser firefox \
  --env "PASEJO_DEFAULT_STORE=work" \
  --env "PINENTRY_PROGRAM=/usr/bin/pinentry-gnome3"
```

`install-manifest` supports Linux, macOS and Windows. CI compiles and tests the
Windows path on Windows, but nobody has driven a real browser through the host
on Windows. Safari is not supported.

The extension and the host agree on a protocol version and refuse to work with
each other when they differ. The host speaks version 3, and the extension
accepts versions 2 and 3. Against a host speaking any other version N the popup
says "Host speaks protocol N, extension speaks protocol 3. Update the pasejo
binary or the extension so both ends match."; see
[Upgrading](../installation/upgrading.md).

## Filling a credential

Open a site you have a credential for, click the pasejo toolbar icon or press
Ctrl+Shift+L (⌘+Shift+L on macOS), and pick a match with "Fill" or by clicking
its row. The list of matches carries no password and no one-time code. Picking a
match asks the host to release that one credential for the page's hostname; the
host decrypts the store again, checks that the secret still matches, and only then
returns the password, which goes straight into the page. The popup closes shortly
after a successful fill. When a release takes longer than a second, typically
because an identity on a security key waits for a touch, the popup says "Waiting
for pasejo to decrypt NAME. If your identity is on a security key, touch it now."

- The fill puts a credential only into fields you can see. Before it releases
  anything, the extension checks that the tab still shows the origin the popup
  searched for, and that each frame's origin, as the browser reports it, matches
  the secret the way the host matched it. Frames of other sites are skipped. With
  only the access that opening the popup grants, the browser keeps frames of
  other origins out of reach, so a login form in a cross-origin frame is not
  filled.
- On the first step of a multi-step login, where the page has a username field
  and no password field, the fill puts in the username alone and the popup says
  so; open the popup again on the password page.
- Opening the popup grants access to the current tab only, and the grant ends
  when the tab navigates to another origin.

A secret can carry its own fill policy in its fields:

| Field | Effect |
|---|---|
| `pasejo-fill: never` | The secret never appears in the browser. |
| `pasejo-fill: exact-host` | The secret matches only the exact host of one of its URL fields. |
| `pasejo-confirm: always` | The popup asks before every fill. |

`pasejo-confirm` is enforced by the extension: the popup asks "Fill NAME into
HOST? This secret asks to be confirmed every time." and releases nothing until you
choose "Fill now", which stays inactive for half a second so a double-click on
"Fill" cannot confirm. The host enforces both `pasejo-fill` values itself.

## Choosing a store

The popup searches the default store, or the store you pick from its "Store"
dropdown, which marks the default store with "(default)" and remembers your pick
per hostname. "Refresh" asks the host for the list of stores again and repeats the
search, so a store you added with the CLI while the popup was open shows up
without reopening it.

With more than one store, "All stores" at the top of the dropdown searches every
store at once. Each store answers on its own, so a store that waits for a security
key touch, a pull hook or a server does not hold back the others. While the
answers arrive, the status line counts them, for example "Searching for
example.com… (2/3 stores answered)", and matches appear as their store answers,
sorted by how well they match the page. A store that answers with an error, or
not within the 30 seconds the extension waits for each reply, is skipped, and the
final status names it: "2 matches. (1 store(s) skipped: work)" or "No matches for
example.com (1 store(s) skipped: work)." Pick the skipped store on its own to see
its error.

## When nothing is filled

When the fill leaves the page alone, the status line says why. NAME is the
secret's name.

| Message | Cause |
|---|---|
| "Nothing filled. The login field for NAME is hidden on this page." | The field, or an element around it, is not rendered, has no size or is nearly transparent. |
| "Nothing filled. The login field for NAME is outside the visible part of the page." | Scrolling cannot bring the field into view. |
| "Nothing filled. Something on the page lies over the login field for NAME." | Another element covers the middle of the field. |
| "Nothing filled. Frames from sites that NAME does not match were skipped." | Frames on sites the secret does not match were skipped, and no other frame could be filled. |
| "No frame on the page had a fillable password input." | The page has no field the fill recognizes. |
| "The page changed since pasejo opened. Reopen pasejo on this page to fill it." | You switched tabs, or the tab navigated to another origin, after the popup searched. |
| "pasejo cannot fill this page. Browsers keep extensions off some pages, such as their own settings and add-on stores." | The browser refused to let the extension into the page. |
| "The host did not release this credential for this site. Refresh and pick the match again." | The secret no longer matches the page, for example because it changed since the search. |

A page that hides a field or lays something over it would otherwise collect a
credential you cannot see go in.

## One-time codes

When the secret has a TOTP entry under the same name and one of its URL fields
names the page's exact host, the release carries the current code, and the fill
puts it into the page's one-time-code field. That works on the login page and on a
standalone second-factor step: open the popup on the step that asks for the code
and pick the match, and the popup says "Filled the one-time code for NAME." The
extension recognizes the field by `autocomplete="one-time-code"` first, then by a
short list of names such as `otp`, `totp`, `2fa` or `verification-code`; a field
named only `code` or `token` is not taken, so a coupon or postal code field stays
empty.

When the release carries a code and the page has no field for it, the popup shows
the code on the picked row as "OTP: 123456", adds "Its one-time code is shown
below." to the status line and stays open, so you can type the code in. A match
through a sibling subdomain or through the secret's name releases the password
without the code, and HOTP codes are never released. The extension never writes
to the clipboard; for a copied code, use `pasejo otp show --clip`.

## Look-alike warnings

When nothing matches the page, the host compares the page's domain with the
domains in the URL fields of your secrets. When one could be mistaken for the
other, the popup warns: "Careful: you have no login for exarnple.com, but it looks
like example.com, where you do. Check the address bar before you enter anything."

The host compares registrable domains, the part a person registers, such as
`example.com` or `example.co.uk`, split into the name and its public suffix. Two
domains look alike when either holds:

- Their names look the same once confusable characters are folded together:
  Unicode homoglyphs such as a Cyrillic `а` for a Latin `a`, and `0` and `o`, `1`,
  `i` and `l`, `rn` and `m`, `vv` and `w`. This rule applies whatever the public
  suffixes are, so `example.co.uk` resembles `example.com`.
- They share a public suffix and their folded names are one inserted, removed,
  replaced or swapped character apart, as `exmaple.com` and `exampl.com` are from
  `example.com`. Names shorter than four characters are not compared this way.

With a secret whose `url` field is `https://login.example.com`,
`pasejo browser query` shows what the host answers:

```console
$ pasejo browser query exarnple.com
{"results":[],"lookalikes":["example.com"]}
$ pasejo browser query example.co.uk
{"results":[],"lookalikes":["example.com"]}
$ pasejo browser query exmaple.com
{"results":[],"lookalikes":["example.com"]}
```

Secret names are not consulted, secrets with `pasejo-fill: never` contribute
nothing, and no warning appears when the page's own registrable domain is among
the stored ones. The popup names at most three domains, in their ASCII form, so an
internationalized domain shows as `xn--…` and cannot imitate another one in the
warning itself.

## Stores on a pasejo server

The host also fills from stores your installation holds on a
[pasejo server](../organizations/_index.md). Such a store needs no file and no pull
hook: for the list of matches the host reads only the store's lookup
data from the server, and for a fill only the one secret you picked, so the host
contacts the server on every search and every fill.

Before it reads anything, the host applies the
[organization's policies](../organizations/policies.md). A fill releases a value,
so `min_client_version`, `key_protection` and policy keys this pasejo does not
know can refuse it, and the server can refuse a request under a policy it
enforces. The popup then shows the refusal and who set the policy instead of a
generic error:

| Message | Cause |
|---|---|
| "The organization requires pasejo VERSION or later; update pasejo." | The installed pasejo is older than `min_client_version`. |
| "The organization requires verified key protection for this device." (or "hardware") | The identities fall short of `key_protection`. |
| "This pasejo does not know the organization's policy KEY; update pasejo." | The organization sets a key this pasejo cannot read. |
| "The server refused this under the organization's policy KEY." | The server enforced a policy, such as `allowed_networks`. |
| "The organization's policy KEY forbids this." | Any other refusal. |

The second sentence names the source: "Set by the organization.", "Set by this
computer's management." or "Set by the server's operator."

## Release log

Every credential the host releases is recorded in a local release log before the
password reaches the page. `pasejo browser log` prints it:

```console
$ pasejo browser log
Time	Domain	Store	Secret	Caller	Kind
2025-11-06T12:00:00Z	example.com	personal	alice	chrome-extension://abcdefgh/	password
```

Each entry names the time in UTC, the domain the credential was released for, the
store, the secret's name, the extension that asked and the kind of release.
Passwords, one-time codes and other field values are never logged, and neither
are searches or refused fills. When the host cannot write the entry, it releases
nothing and the popup says "pasejo could not record the release in its release
log, so it released nothing." The log lives at `pasejo/browser-releases.jsonl` in
the local data directory; see [pasejo browser](../commands/pasejo-cmd-browser.md)
for its rotation.

## Identities

The host has no terminal to ask for a passphrase, so it skips passphrase-protected
age identities and encrypted SSH keys. Register an unencrypted identity file,
protected by file permissions and disk encryption, or an identity on a security
key. With an identity on a YubiKey every decryption goes through the key, so you
can confirm each fill with a touch; see [Use YubiKeys](../guides/how-to-use-yubikeys.md).

## Keyboard shortcut

The default shortcut that opens the popup is Ctrl+Shift+L (⌘+Shift+L on macOS).
Rebind it in a Chromium-family browser at `chrome://extensions/shortcuts`, and in
Firefox at `about:addons` under the gear menu, "Manage Extension Shortcuts".

## Languages

The popup and its messages come in English, German, Spanish, French, Italian,
Japanese, Korean and Chinese, the same eight languages as the CLI. The browser
picks the language matching its own user interface and falls back to English.

## Verifying a release

The extension has no published release yet. Its release workflow publishes each
release on GitHub with `pasejo-firefox.xpi`, `pasejo-chromium.zip`, a
`SHA256SUMS` file with their hashes and `SHA256SUMS.bundle`, a cosign keyless
signature made by the workflow for the release's tag. Check the signature and the
archives, with `<version>` the release without its leading `v`:

```shell
cosign verify-blob SHA256SUMS \
  --bundle SHA256SUMS.bundle \
  --certificate-identity "https://github.com/metio/pasejo-web-extension/.github/workflows/release.yml@refs/tags/v<version>" \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
sha256sum --ignore-missing -c SHA256SUMS
```

The first command proves that the checksum file came from the release workflow
running on that tag, the second that the archives next to it match it. The
archives are reproducible, so a build of the tagged source yields the same hashes:

```shell
git clone https://github.com/metio/pasejo-web-extension
cd pasejo-web-extension
git checkout v<version>
./package.sh <version>
diff dist/SHA256SUMS /path/to/downloaded/SHA256SUMS
```

The archive bytes depend on the compressor. The release workflow uses Info-ZIP
`zip` on Ubuntu, so another zip implementation or version may produce different
hashes from identical contents.

## Limits

- The popup is the only entry point. The extension draws nothing inside web pages,
  which a page could overlay.
- The extension adds no secrets. New logins are added with the CLI or the
  [Android app](android/_index.md); the one exception is passkeys, which a website's
  registration saves into the store you pick once passkeys are turned on in the
  extension's options.
- Installing the extension grants it no access to any website. Its host
  permissions are optional, and the browser asks for them only when you turn on
  passkeys in the extension's options.
