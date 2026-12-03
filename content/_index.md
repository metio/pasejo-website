---
title: "pasejo"
description: "age-encrypted password stores for people and teams, with a command line, an Android app, a browser extension and a server you run yourself."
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

- [Get started](/get-started/): the concepts and a first store in six commands.
- [Install the CLI](/installation/cli/): signed release binaries for Linux, macOS
  and Windows, or `cargo install`.
- [Clients](/clients/): the command line, the Android app, the browser extension
  and the fnox plugin.
- [Guides](/guides/): stores, identities, recipients, secrets, hooks, Git and
  YubiKeys.
- [Commands](/commands/): every subcommand with its help output.
- [Organizations](/organizations/): members and roles, policies, devices and the
  browser console of an organization on a pasejo server.
- [Hosted service](/hosted/): pasejo-server run by metio at app.pasejo.org,
  with passkey sign-up, plans per seat and an export to your own server. Not
  open yet.
- [Self-hosting](/self-hosting/): run pasejo-server, serve secrets to
  Kubernetes through External Secrets Operator, and deploy both with
  [kurly](/self-hosting/kubernetes/).
- [Migrations](/migrations/): move from pass, passage or gopass, or export to
  Bitwarden.
- [Compliance](/compliance/): which controls of ISO/IEC 27001, SOC 2, NIST,
  BSI, NIS2, DORA and PCI DSS pasejo supports, and what your organisation does
  itself.

## Project

- Source and releases of the CLI, the server and the bridge:
  [github.com/metio/pasejo](https://github.com/metio/pasejo)
- The Android app: [github.com/metio/pasejo-android](https://github.com/metio/pasejo-android)
- The browser extension: [github.com/metio/pasejo-web-extension](https://github.com/metio/pasejo-web-extension)
- The fnox plugin: [github.com/metio/fnox-plugin-pasejo](https://github.com/metio/fnox-plugin-pasejo)
- This site: [github.com/metio/pasejo-website](https://github.com/metio/pasejo-website)
