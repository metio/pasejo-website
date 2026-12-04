---
title: "Browser extension"
description: "Fill credentials from a local pasejo store into web forms in Firefox and Chromium-family browsers."
weight: 2
---

The browser extension fills credentials from your local pasejo stores into web
forms. It talks over native messaging to `pasejo browser host`, a process of the
CLI that decrypts the store again for every request. Nothing is cached, nothing is
sent over the network, and the extension collects no data. Its source is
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
accepts versions 2 and 3, so it also works with the hosts of older pasejo
releases, which speak version 2. A copy of the extension built before commit
[`27dc9a2`](https://github.com/metio/pasejo-web-extension/commit/27dc9a2)
accepts only version 2; see [Upgrading](../installation/upgrading.md).

## Filling a credential

Open a site you have a credential for, click the pasejo toolbar icon or press
Ctrl+Shift+L (⌘+Shift+L on macOS), and pick a match. The list of matches carries
no password and no one-time code. Picking a match asks the host to release that one
credential for the page's hostname; the host decrypts the store again, checks that
the secret still matches, and only then returns the password, which goes straight
into the page.

- The fill puts a credential only into fields you can see, in the page and in
  frames of the page's own origin. Login forms in cross-origin frames are not
  filled.
- When the secret has a TOTP entry under the same name and one of its URL fields
  names the page's exact host, the fill also fills the one-time-code field. HOTP
  codes are never filled.
- When nothing matches but the page's domain looks like one of your stored
  domains, the popup warns that you have a login for the domain it resembles.
- The extension holds no host permissions. Opening the popup grants access to the
  current tab only, and the grant ends when the tab navigates to another origin.

A secret can carry its own fill policy in its fields:

| Field | Effect |
|---|---|
| `pasejo-fill: never` | The secret never appears in the browser. |
| `pasejo-fill: exact-host` | The secret matches only the exact host of one of its URL fields. |
| `pasejo-confirm: always` | The popup asks before every fill. |

The popup searches the default store, or the store you pick from its dropdown,
which it remembers per hostname. With several stores, "All stores" searches every
one of them.

## Identities

The host has no terminal to ask for a passphrase, so it skips passphrase-protected
age identities and encrypted SSH keys. Register an unencrypted identity file,
protected by file permissions and disk encryption, or an identity on a security
key. With an identity on a YubiKey every decryption goes through the key, so you
can confirm each fill with a touch; see [Use YubiKeys](../guides/how-to-use-yubikeys.md).

## Limits

- The popup is the only entry point. The extension draws nothing inside web pages,
  which a page could overlay.
- The extension only reads. New secrets are added with the CLI.
