---
title: "pasejo"
description: "age-encrypted password stores for people and teams, with an Android app, a browser extension, a browser console, a command line and a server you run yourself."
---

pasejo keeps secrets in stores encrypted with [age](https://age-encryption.org/).
A store is a single file that you keep wherever you like, in a Git repository for
example, and that everyone whose key is one of its recipients can open. For a team,
a pasejo server you run yourself holds remote stores, signs people in through your
identity provider and records every read in a tamper-evident [audit trail](/self-hosting/audit/), without
ever seeing a secret.

> [!IMPORTANT]
> pasejo relies on the [age crate](https://crates.io/crates/age), which is itself in
> beta and not intended for production use. pasejo is therefore not intended for
> production use either.

## Where to start

- [Get started](/get-started/): the two kinds of store, the concepts every
  client shares, and a first step with each client.
- [Clients](/clients/): the Android app, the browser extension, the browser
  console and the command line, what each can do and where it runs.
- [Organizations](/organizations/): members and roles, devices and policies of
  an organization on a pasejo server.
- [Hosted service](/hosted/): pasejo-server run by metio at app.pasejo.org,
  with passkey sign-up, plans per seat and an export to your own server. Not
  open yet.
- [Self-hosting](/self-hosting/): run pasejo-server, serve secrets to
  Kubernetes through External Secrets Operator, and deploy both with
  [kurly](/self-hosting/kubernetes/).
- [Commands](/commands/): the command line's reference, every subcommand with
  its help output.
- [Migrations](/migrations/): import from pass, passage, gopass, Bitwarden,
  KeePassXC, Firefox, Apple Passwords or Google Password Manager, or export to
  Bitwarden or Google Password Manager.
- [Compliance](/compliance/): which controls of ISO/IEC 27001, SOC 2, NIST,
  BSI, NIS2, DORA and PCI DSS pasejo supports, and what your organisation does
  itself.

## Project

- Source and releases of the CLI, the server and the bridge:
  [github.com/metio/pasejo](https://github.com/metio/pasejo)
- The Android app: [github.com/metio/pasejo-android](https://github.com/metio/pasejo-android)
- The browser extension: [github.com/metio/pasejo-web-extension](https://github.com/metio/pasejo-web-extension)
- The fnox plugin: [github.com/metio/fnox-plugin-pasejo](https://github.com/metio/fnox-plugin-pasejo)
- The varlock plugin: [github.com/metio/varlock-plugin-pasejo](https://github.com/metio/varlock-plugin-pasejo)
- This site: [github.com/metio/pasejo-website](https://github.com/metio/pasejo-website)
