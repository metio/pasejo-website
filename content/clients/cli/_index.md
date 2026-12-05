---
title: "Command line"
description: "The pasejo CLI: stores, identities, recipients, secrets and one-time passwords from a terminal."
weight: 5
aliases:
  - /guides/
---

The `pasejo` command line manages local store files and the remote stores of a
pasejo server. Its main features:

- several stores, each with its own recipients and identities;
- SSH and age keys as identities and recipients, and identities on YubiKeys
  through age-plugin-yubikey;
- text secrets and one-time passwords (TOTP and HOTP);
- [passkeys](../passkeys.md) with `pasejo passkey`, which lists
  and removes them and decides which stores accept them;
- clipboard support for secrets and one-time passwords;
- completions for bash, elvish, fish, PowerShell and zsh;
- hooks that run commands before a store is read and after it is written, which
  keep a store in sync with a Git repository;
- `pasejo exec` and `pasejo secret resolve`, which hand secrets to other
  programs;
- `pasejo browser host`, the native-messaging host behind the
  [browser extension](../browser-extension/_index.md);
- `pasejo secret-service`, which serves stores to desktop applications as the
  freedesktop [Secret Service](how-to-use-pasejo-as-secret-service.md)
  on Linux;
- sign-in to a [pasejo server](../../self-hosting/server.md) and the
  [organizations](../../organizations/_index.md) on it.

The interface is translated into eight languages: English, German, Spanish,
French, Italian, Japanese, Korean and Chinese.

## Install

[Install the CLI](installation.md) from the signed release archives or
with `cargo install pasejo`, then follow the
[quickstart](../../get-started/quickstart.md).

## Everyday tasks

- [Add a store](how-to-add-store.md): register a store and make it the default.
- [Create age identities](how-to-create-age-identity.md): the private keys that decrypt stores, with age-keygen or ssh-keygen.
- [Create age recipients](how-to-create-age-recipient.md): the public keys that stores are encrypted to.
- [Add identities](how-to-add-identity.md): to one store or to every store.
- [Add recipients](how-to-add-recipient.md): from a file or from a Codeberg, GitHub or GitLab account.
- [Add secrets](how-to-add-secret.md): single-line and multi-line secrets, read from stdin or generated.
- [Add one-time passwords](how-to-add-otp.md): TOTP and HOTP entries by secret, URL or QR code.
- [Show secrets](how-to-show-secret.md): print a secret, one of its lines or a QR code, or copy it to the clipboard.
- [Enable shell completions](how-to-enable-shell-completions.md): bash, elvish, fish, PowerShell and zsh.
- [Check password strength](how-to-audit-secrets.md): score the passwords of a store with `secret audit`.
- [Search secrets](how-to-search-secrets.md): find secrets by their content with `secret grep`, as plain text or a regular expression.
- [Move a file store to a server](how-to-migrate-store.md): copy a file store into a remote store of an organization with `store migrate`.
- [Copy and move entries between stores](how-to-copy-move-entries.md): copy or move a secret or a one-time password into another store with `--to-store`, and see who can read it there.
- [Move a store to post-quantum recipients](how-to-move-to-post-quantum.md): replace a file store's classic recipients with post-quantum age keys.

## Together with other tools

- [Use pasejo with Git](how-to-use-pasejo-with-git.md): keep a store in a Git repository, with diff and merge drivers.
- [Use hooks](how-to-use-hooks.md): run commands before a store is read and after it is written.
- [Use pasejo with systemd](how-to-use-pasejo-with-systemd.md): pull every store when you log in.
- [Use YubiKeys](how-to-use-yubikeys.md): keep identities on YubiKeys and confirm each browser fill with a touch.
- [Use pasejo as the desktop's Secret Service](how-to-use-pasejo-as-secret-service.md): keep the passwords of desktop applications in a pasejo store instead of GNOME Keyring or KWallet.
- [Serve secrets to systemd units as credentials](how-to-serve-secrets-to-systemd-units.md): hand a secret to a systemd service through `LoadCredential=`.

## Reference

The [command reference](../../commands/_index.md) lists every subcommand with
its help output, the environment variables pasejo reads, and how concurrent
invocations share a store.
