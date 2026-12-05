---
title: "Get started"
description: "The two kinds of store, the clients that open them, and a first store."
weight: 10
---

pasejo keeps secrets in stores encrypted with [age](https://age-encryption.org/). A store is either a **store file**, which you keep wherever you like and which everyone whose key is one of its recipients can open, or a **remote store** on a [pasejo server](../self-hosting/server.md), which holds the stores of an organization, signs people in through your identity provider and records every read in an [audit trail](../self-hosting/audit.md).

Several clients work with the same stores and organizations:

- The [Android app](../clients/android/_index.md) opens store files on the phone and the stores of a server, and fills logins in apps and browsers through Android's autofill framework.
- The [browser extension](../clients/browser-extension/_index.md) fills credentials from a store into web forms in Firefox and Chromium-family browsers, through the native-messaging host of the CLI.
- The [browser console](../clients/console/_index.md) administers an organization on a server.
- The [command line](../clients/cli/_index.md) manages store files and the remote stores of a server.

[Self-hosting](../self-hosting/_index.md) describes how to run pasejo-server for a team.

## Pages

- [Concepts](concepts.md): stores, identities, recipients, secrets and one-time passwords, the words every other page uses.
- [Quickstart](quickstart.md): from an installed CLI to a first secret in six commands.
