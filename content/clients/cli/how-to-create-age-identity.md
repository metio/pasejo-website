---
title: "Create age identities"
description: "Create the private keys that decrypt stores, with age-keygen or ssh-keygen."
weight: 3
aliases:
  - /guides/how-to-create-age-identity/
---

age identities are used to decrypt stores in `pasejo`. This guide will help you create age identity files that can be used with your `pasejo` configuration.

## Native age identities

You can create age identity files using the `age-keygen` command line tool. For example, to create a new post-quantum identity file, run:

```shell
age-keygen -pq --output ~/.local/share/pasejo/identities/my-identity.age
```

`-pq` creates a hybrid ML-KEM-768 + X25519 identity, whose recipient starts with `age1pq1`. A new store takes post-quantum recipients only, unless you pass `--allow-classic` to `pasejo recipient add`; see [Move a store to post-quantum recipients](how-to-move-to-post-quantum.md).

This will create a new identity file at the specified path. You can add this file to your store using the `pasejo identity add` command and use it to decrypt stores. Refer to the [age-keygen documentation](https://filippo.io/age/age-keygen.1) for more details on how to use it.

## SSH keys as age identities

You can also use SSH keys as age identities. Use the `ssh-keygen` command to create a new SSH key pair, which can then be used as an age identity. For example, to create a new SSH key pair, run:

```shell
ssh-keygen -t ed25519 -f ~/.local/share/pasejo/identities/my-identity.ssh
```

This will create a new identity file at the specified path. You can then add this file to your store using the `pasejo identity add` command and use it to decrypt stores. Refer to the [ssh-keygen documentation](https://man.openbsd.org/ssh-keygen) for more details on how to use it. SSH keys are classic keys: a store encrypted to one is readable by whoever breaks the key with a quantum computer.
