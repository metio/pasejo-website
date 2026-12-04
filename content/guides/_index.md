---
title: "Guides"
description: "pasejo together with Git, hooks, systemd, YubiKeys and the desktop's Secret Service."
weight: 40
---

These guides set pasejo up together with other tools. The everyday tasks of the command line, such as adding stores, identities, recipients and secrets, are under [Command line](../clients/cli/_index.md).

- [Use pasejo with Git](how-to-use-pasejo-with-git.md): keep a store in a Git repository, with diff and merge drivers.
- [Use hooks](how-to-use-hooks.md): run commands before a store is read and after it is written.
- [Use pasejo with systemd](how-to-use-pasejo-with-systemd.md): pull every store when you log in.
- [Use YubiKeys](how-to-use-yubikeys.md): keep identities on YubiKeys and confirm each browser fill with a touch.
- [Use pasejo as the desktop's Secret Service](how-to-use-pasejo-as-secret-service.md): keep the passwords of desktop applications in a pasejo store instead of GNOME Keyring or KWallet.
- [Serve secrets to systemd units as credentials](how-to-serve-secrets-to-systemd-units.md): hand a secret to a systemd service through `LoadCredential=`.
