---
title: "Check password strength"
description: "Score the passwords of a store from 0 to 100 with pasejo secret audit."
weight: 11
---

[pasejo secret audit](../../commands/pasejo-cmd-secret.md) prints a strength score from 0 to 100 for the password of every secret in a store, or of one secret. The score is a heuristic over the password's length and characters: it does not compare the password against lists of common or leaked passwords, so `password` still scores 56.

## Audit a store

Without a secret name, the command scores every secret of the selected store, sorted by name:

```console
$ pasejo secret audit
bank/main: 100/100
mail/work: 100/100
router/admin: 56/100
web/example: 46.400000000000006/100
```

`--store` selects another store than the default one. The command reads the store and never writes it, so it runs no push hooks.

## Audit one secret

Name the secret to score it alone:

```console
$ pasejo secret audit router/admin
router/admin: 56/100
```

A name that the store does not hold ends the command with `Error: No secret found at 'nope'` and exit status 1.

## The scored line

The score covers the first line of a secret that is not blank, which is where pasejo expects the password. Metadata lines such as `login: alice` or `url: https://example.com` below it do not change the score.

## The score

The score comes from the scorer of the [passwords](https://crates.io/crates/passwords) crate, and the command prints it unrounded:

- the length sets the ceiling: 80 for eight characters, 95 for ten and 100 from eleven on;
- a password without digits, without lowercase or uppercase letters or without spaces loses part of that ceiling, and mixed case and symbols add a point each;
- repeated characters, adjacent or not, and evenly stepped runs such as `abc` or `123` lower the score in proportion to their share of the password;
- every character outside ASCII letters, digits, symbols and spaces adds 20 points, up to 100.

The crate describes 0 to 40 as dangerous, 40 to 80 as weak, 80 to 95 as good to strong and 95 and above as very strong, and calls the scores heuristic estimates that do not predict cracking time. A secret below 80 is worth replacing with a generated password:

```shell
pasejo secret generate --length 32 router/admin
```

`secret generate` asks before it overwrites an existing secret unless `--force` is given; see [secret](../../commands/pasejo-cmd-secret.md) for its options.
