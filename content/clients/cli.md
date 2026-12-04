---
title: "Command line"
description: "The pasejo CLI: stores, identities, recipients, secrets and one-time passwords from a terminal."
weight: 1
---

The `pasejo` command line manages local store files and the remote stores of a
pasejo server. Its main features:

- several stores, each with its own recipients and identities;
- SSH and age keys as identities and recipients, and identities on YubiKeys
  through age-plugin-yubikey;
- text secrets and one-time passwords (TOTP and HOTP);
- clipboard support for secrets and one-time passwords;
- completions for bash, elvish, fish, PowerShell and zsh;
- hooks that run commands before a store is read and after it is written, which
  keep a store in sync with a Git repository;
- `pasejo exec` and `pasejo secret resolve`, which hand secrets to other
  programs;
- `pasejo browser host`, the native-messaging host behind the
  [browser extension](browser-extension.md);
- `pasejo secret-service`, which serves stores to desktop applications as the
  freedesktop [Secret Service](../guides/how-to-use-pasejo-as-secret-service.md)
  on Linux, from release 2026.12.4;
- sign-in to a [pasejo server](../self-hosting/server.md) and the
  [organizations](../organizations/_index.md) on it.

The interface is translated into eight languages: English, German, Spanish,
French, Italian, Japanese, Korean and Chinese.

## Install

[Install the CLI](../installation/cli.md) from the signed release archives or
with `cargo install pasejo`, then follow the
[quickstart](../get-started/quickstart.md).

## Reference

- [Commands](../commands/_index.md): every subcommand with its help output, the
  environment variables pasejo reads, and how concurrent invocations share a
  store.
- [Guides](../guides/_index.md): step-by-step instructions for common tasks.
