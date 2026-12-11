---
title: "Clients"
description: "The Android app, the browser extension, the browser console and the command line: what each is for, where it runs and what it can do."
weight: 30
aliases:
  - /installation/
---

Every pasejo client works with the same stores and the same organizations, so a
team can mix them: one person on the Android app, another filling logins in a
desktop browser, an admin approving devices in the browser console and a CI job
reading secrets on the command line. A store file opens in every client whose
key is one of its recipients, and a store on a pasejo server is shared by the
approved devices of its organization, whichever client each device is.

## The clients

- [Android app](android/_index.md) keeps store files and the stores of a pasejo
  server on a phone. It reveals and edits secrets, shows one-time codes, fills
  logins in apps and browsers through Android's autofill and saves logins you
  type. It runs on Android 13 or later.
- [Browser extension](browser-extension/_index.md) fills logins, one-time codes and
  passkeys from pasejo stores into web pages in Firefox and Chromium-family
  browsers. It reads the stores through `pasejo browser host`, a process of the
  command line, so it runs on computers where the command line is installed.
- [Browser console](console/_index.md) administers an organization on a pasejo server
  from a web browser, without installing anything: it approves devices, runs the
  changes the server asks for, decides access reviews and verifies the audit
  log. pasejo-server serves it, and it never shows a secret value.
- [Command line](cli/_index.md) manages store files and the stores of a server
  from a terminal, administers organizations, imports from and exports to other
  password managers, and hands secrets to scripts and services. It runs on
  Linux, macOS and Windows.

Passkeys span the browser extension and the command line; see
[Use passkeys](passkeys.md) to keep passkeys in stores, sign in with them in the
browser and decide which stores accept them.

Other tools read pasejo stores as well: the fnox and varlock plugins through the
command line, and the External Secrets bridge from a pasejo server. See
[Integrations](../integrations/_index.md).

## Capabilities

An empty cell means the client does not do it.

| | Android app | Browser extension | Browser console | Command line |
| --- | --- | --- | --- | --- |
| Store files | Open, create and edit them on the phone, on a cloud drive or in a Git repository over SSH | Fills from the store files the command line has registered | | Create, read and edit them; keep them in sync through hooks, for example with Git |
| Stores on a server | Read, add, edit, rename and remove secrets; offline reads where the organization allows them | Fills from them | Shows store names, grants and entry counts; never secret values | Create stores, read and edit secrets, grant access, rewrite a store under its current keys, move a file store to a server |
| Filling logins | Autofill in apps and browsers, and saving the logins you type | Fills web forms in Firefox and Chromium-family browsers | | Runs the extension's host, `pasejo browser host` |
| One-time codes | TOTP codes, and HOTP codes from store files; autofill fills them into code fields | Fills the TOTP code with the login when a URL of the secret names the page's host | | TOTP and HOTP: add them by secret, URL or QR code, show and copy codes |
| Passkeys | | Signs in with passkeys kept in pasejo stores, and saves new ones there | | Lists and removes passkeys, and sets whether a store accepts them |
| Organization administration | | | Creates organizations; shows members, teams, devices, stores and policies; runs pending actions, decides access reviews and verifies the audit log | Members and roles, teams, policies, invitations, webhooks, SCIM tokens, access reviews and the audit log |
| Approving devices | Shows the command an approver runs for the phone | | Approves a device after you type the fingerprint shown on it | `pasejo org approve` |
| Import and export | Imports from Google Password Manager; exports store files for it | | | Imports from pass, passage, gopass, Bitwarden, KeePassXC, Firefox, Apple Passwords and Google Password Manager; exports for Bitwarden and Google Password Manager |
| Scripting and automation | | | | Environment variables for commands (`pasejo exec`), values as JSON for other programs (`pasejo secret resolve`), and on Linux systemd credentials and the desktop's Secret Service |
| Platforms | Android 13 or later | Firefox 142 or later and Chromium-family browsers, on Linux, macOS and Windows | A web browser, served by pasejo-server | Linux, macOS and Windows, on x86_64 and aarch64 |

## Which to choose

The choice follows from where you need your secrets and what you do with them.
Many people use more than one client, and a team does not need to agree on one.

- To read and fill logins on a phone, use the Android app. It needs no computer:
  it creates store files of its own, and opens store files on the phone, on a
  cloud drive or in a Git repository.
- To fill logins and passkeys in a desktop browser, use the browser extension
  together with the command line, which it needs as its host.
- To administer an organization or approve a new device without installing
  anything, use the browser console. A secret value never reaches it, so
  changing a secret needs the Android app or the command line.
- To work in a terminal, script against your stores, serve secrets to services,
  or import from a password manager other than Google Password Manager, use the
  command line.

An organization on a [pasejo server](../self-hosting/server.md) treats every
client as a [device](../organizations/devices.md): each one is approved once, and
the organization's [policies](../organizations/policies.md) apply to all of them.
