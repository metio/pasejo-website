---
title: "Reference"
description: "The browser extension's release log, keyboard shortcut, languages and limits."
weight: 2
---

Installation and identities are described under [Browser extension](_index.md),
and filling credentials under [Everyday use](everyday-use.md).

## Release log

Every credential the host releases is recorded in a local release log before the
password reaches the page. `pasejo browser log` prints it:

```console
$ pasejo browser log
Time	Domain	Store	Secret	Caller	Kind
2025-11-06T12:00:00Z	example.com	personal	alice	chrome-extension://abcdefgh/	password
```

Each entry names the time in UTC, the domain the credential was released for, the
store, the secret's name, the extension that asked and the kind of release. For a
password, the domain is the host of the page; the log file also keeps the page's
origin, such as `http://192.168.1.1`, in each entry's `origin` field, which
`pasejo browser log` does not print, so a release to a page served over `http`
can be told apart from one over `https`.
Passwords, one-time codes and other field values are never logged, and neither
are searches or refused fills. When the host cannot write the entry, it releases
nothing and the popup says "pasejo could not record the release in its release
log, so it released nothing." The log lives at `pasejo/browser-releases.jsonl` in
the local data directory; see [pasejo browser](../../commands/pasejo-cmd-browser.md)
for its rotation.

## Keyboard shortcut

The default shortcut that opens the popup is Ctrl+Shift+L (⌘+Shift+L on macOS).
Rebind it in a Chromium-family browser at `chrome://extensions/shortcuts`, and in
Firefox at `about:addons` under the gear menu, "Manage Extension Shortcuts".

## Languages

The popup and its messages come in English, German, Spanish, French, Italian,
Japanese, Korean and Chinese, the same eight languages as the CLI. The browser
picks the language matching its own user interface and falls back to English.

## Limits

- The popup and the passkey window are the only places the extension shows
  anything. It draws nothing inside web pages, which a page could overlay.
- The extension adds no secrets. New logins are added with the CLI or the
  [Android app](../android/_index.md); the one exception is passkeys, which a website's
  registration saves into the store you pick once
  [passkeys](everyday-use.md#passkeys) are turned on in the extension's options.
- Installing the extension grants it no access to any website. Its host
  permissions are optional, and the browser asks for them only when you turn on
  passkeys in the extension's options.
