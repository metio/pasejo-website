---
title: "Account and sign-in"
description: "Sign up for the hosted service with a passkey, keep recovery codes and a second passkey, and know what recovering an account gives back."
weight: 1
---

An account on the hosted service is one person, identified by a passkey. The service collects no email address and no password: you sign up with a display name and a passkey, and sign in with that passkey from then on. Signing in proves who you are to the service; reading a store additionally needs a device your organization approved, so an account alone never decrypts a secret.

## Signing up

1. Open app.pasejo.org and choose to create an account. An invitation link leads to the same page.
2. Enter a display name and pass the bot challenge on the page.
3. Your browser or phone creates a passkey for app.pasejo.org. The service asks for user verification, such as a fingerprint, a face scan or the device PIN.
4. The page shows ten recovery codes once. Store them offline.
5. The page asks you to add a second passkey. Add one on a different device or provider, for example a hardware security key beside a passkey synced by your phone, so that losing one does not lock you out.

The passkey belongs to app.pasejo.org and nowhere else; pasejo.org, this site, can neither request nor use it.

A newly created account belongs to no organization. You then either [create an organization](organizations.md#creating-an-organization), which starts a subscription, or join one through an [invitation](organizations.md#invitations).

## Signing in

Sign-in uses discoverable passkeys, so the page asks for no user name: your browser or phone offers the passkeys it holds for app.pasejo.org. Each of the three ways into the service runs the same passkey step:

- **Command line.** `pasejo server login https://app.pasejo.org` prints a link. Open it and sign in with your passkey; the page then shows the label and fingerprint of the device that asks, and you approve it when they name the installation you just started. The CLI then holds a session bound to its own device key.
- **Android app.** The app opens the sign-in page in the system browser and continues once you signed in. Whether a passkey works inside that browser tab depends on the browser and on the passkey provider you use.
- **Browser console.** Signing in to the [console](../clients/console/_index.md) at app.pasejo.org binds the session to the browser's own device key.

A session is bound to the key of the device that started it, and every request is signed with that key. A session someone copied is useless without the device key.

## Recovering an account

Recovering an account restores sign-in and nothing more.

- **Second passkey.** Sign in with it as usual, then register a replacement for the lost one.
- **Recovery code.** A recovery code signs you in once and is then spent. The service makes you register a new passkey straight away and records the recovery in your account's audit chain. You can replace the remaining codes from the account page.

There is no reset by email. Whoever controls a mailbox, or the operator sending the mail, could otherwise take over the account.

## Recovering keys

A recovered account still needs an approved device before it reads a store, because the keys that decrypt stores are wrapped to devices, never to accounts. When you lose one device and keep another approved one, the remaining device approves its replacement. For the case where every device is gone, prepare one of these before you need it:

- **A recovery recipient** for the organization, set with `pasejo org recovery set` and kept offline. `pasejo org recover` uses its identity to export every store as a [file store](../get-started/concepts.md#store).
- **A spare device**: a device registered as one of your own and then kept offline, such as a key pair printed on paper. After an account recovery it signs in with its key and approves your new device, because a device of the same person may add another.

When the only admin of an organization loses every device and has neither, the organization's stores stay unreadable to everyone, metio included. Nobody can restore them.
