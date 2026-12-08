---
title: "Use YubiKeys"
description: "Keep identities on YubiKeys and confirm each browser fill with a touch."
weight: 18
aliases:
  - /guides/how-to-use-yubikeys/
---

You can store age identities on your Yubikeys using [age-plugin-yubikey](https://github.com/str4d/age-plugin-yubikey). Follow its [instructions](https://github.com/str4d/age-plugin-yubikey?tab=readme-ov-file#configuration) to create a new identity, export it to a file, and add it to your store like this:

```shell
# generate a new identity
age-plugin-yubikey --generate --slot SLOT

# export the identity to a file
age-plugin-yubikey --identity --slot SLOT > yubikey-identity.txt

# add the identity to your store
pasejo identity add --file yubikey-identity.txt

# list all recipients on your Yubikey
age-plugin-yubikey --list

# add recipient to your store
pasejo recipient add --public-key RECIPIENT-FROM-YUBIKEY
```

age-plugin-yubikey 0.6.0 and later generate a tagged post-quantum identity by default (`--type tagpq`), whose recipient starts with `age1tagpq1`. Earlier releases generate classic `age1yubikey1…` recipients, which a new store accepts only with `pasejo recipient add --allow-classic` and which a store cannot mix with post-quantum recipients; [Move a store to post-quantum recipients](how-to-move-to-post-quantum.md) replaces them.

We highly recommend using at least two YubiKeys for redundancy. You can add the identities and recipients from both Yubikeys to your store. If you lose one, you can still access your secrets with the other one. `pasejo` will automatically use the first available identity when decrypting a store.

## Policies

`age-plugin-yubikey --generate` accepts `--touch-policy` (`always`, `cached` or `never`, default `always`) and `--pin-policy` (`always`, `once` or `never`, default `once`). With the touch policy `always` the YubiKey needs a touch for every decryption; with `cached` it needs one only when more than 15 seconds have passed since it was last touched. With the PIN policy `once` the plugin keeps the YubiKey's PIN cache between decryptions, so the PIN is asked for once until the YubiKey is unplugged; according to the plugin's documentation this does not work on the YubiKey 4 series. The policies are fixed when the identity is generated.

## Browser use

A YubiKey identity is the way to have the browser extension release each credential only after you confirm it on the key. The native-messaging host behind the extension holds no unlocked store between requests: it decrypts the store for every query and again for every fill, and each decryption runs the plugin once. With the touch policy `always`, opening the extension's popup therefore asks for one touch for each YubiKey-backed store it searches, and filling a credential asks for one more, so no password reaches a page without a touch for that password. This holds as long as no other identity configured for the store can decrypt it, since an identity file on disk needs no touch. With the touch policy `cached`, a fill within 15 seconds of the last touch needs no second one, because the YubiKey itself remembers the touch for that long.

The host has no terminal, so a PIN request from the plugin, and its request to insert a YubiKey that is not plugged in, are shown through pinentry: the program named by `PINENTRY_PROGRAM`, or `pinentry` on the `PATH`. Browsers start the host with a reduced environment, so pin a graphical pinentry when installing the manifest:

```shell
pasejo browser install-manifest --browser firefox --env PINENTRY_PROGRAM=/usr/bin/pinentry-gnome3
```

A pinentry dialog closes itself after 30 seconds. When no pinentry can be found, the host declines the plugin's request instead of asking on a terminal and answers the extension with `identity_locked`. With `ignore-missing-identities` enabled (the default), pasejo leaves out YubiKey identities whose YubiKey is not connected, so a store that can also be decrypted with another identity does not wait for an absent key.

While one store waits for a touch or a PIN, the host keeps answering requests for other stores, and the store itself stays unlocked, so `pasejo` commands in a terminal are not held up. Messages the plugin prints go to the host's standard error, which browsers keep in their logs rather than in the popup. See [`pasejo browser`](../../commands/pasejo-cmd-browser.md) for setting up the host.

## Programs that run pasejo

Programs such as [fnox](../../integrations/fnox-plugin.md) start `pasejo secret resolve` or `pasejo exec` and capture its output, so no terminal shows a prompt. When stderr is not a terminal, both commands send every question an identity asks to pinentry: the PIN or the touch confirmation of a YubiKey, and the passphrase of an encrypted identity file. pasejo starts the program named by `PINENTRY_PROGRAM`, else `pinentry` from the `PATH`, and a dialog closes itself after 30 seconds. They never prompt on the terminal they may share with the program that started them. When stderr is a terminal, the questions appear there as for any other command; stdin plays no part in the choice, since `secret resolve` reads its references from it.

Without a pinentry, the plugin's requests are refused and the plugin reports its own error, and encrypted identity files are left out. When every identity of the store is an encrypted file, the command fails with an error that says a pinentry is needed. Such programs often run with a reduced environment, so set `PINENTRY_PROGRAM` to a graphical pinentry such as `/usr/bin/pinentry-gnome3` in the environment of the program that starts pasejo.

## Desktop applications

The Secret Service holds an unlocked store in memory until it locks, so a YubiKey identity there needs one touch per unlock, and one more after another program changes the store file, instead of one per password. An identity with the touch policy `never` and the PIN policy `never` lets the service unlock a store with nobody present, and every program of your user can then read that store whenever the key is plugged in. See [Use pasejo as the desktop's Secret Service](how-to-use-pasejo-as-secret-service.md#unattended-unlock-with-a-yubikey).
