---
title: "Search secrets"
description: "Find secrets by their content with pasejo secret grep, as plain text or a regular expression."
weight: 12
---

[pasejo secret grep](../../commands/pasejo-cmd-secret.md) decrypts a store and prints the name of every secret whose value contains a search string. It searches values only: a secret name that contains the string does not match, so `pasejo secret list` is the command for finding a secret by name. The examples below run against a store that holds, among others, these two secrets:

```text
web/example:
hunter2
login: alice
url: https://example.com

mail/work:
Tr0ub4dor&3-correct-horse-battery
login: bob@example.org
```

## Plain text

By default the search string is compared as plain text, anywhere in the secret and case-sensitively:

```console
$ pasejo secret grep example
mail/work
web/example
```

The names come sorted. A search without a match prints nothing and exits with status 0, as does a search that differs only in case, such as `pasejo secret grep Login` here. `--store` searches another store than the default one.

## Regular expressions

`--regex` (`-r`) reads the search string as a regular expression in the syntax of the Rust [regex](https://docs.rs/regex/) crate. The expression runs against the whole secret, so `^` and `$` mark the start and end of the secret unless the `m` flag makes them match at every line:

```console
$ pasejo secret grep --regex '^login: \w+@'
$ pasejo secret grep --regex '(?m)^login: \w+@'
mail/work
```

The `i` flag makes a search case-insensitive:

```console
$ pasejo secret grep --regex '(?i)LOGIN: alice'
web/example
```

An expression that does not parse ends the command with the parser's message and exit status 1:

```console
$ pasejo secret grep --regex '('
Error: regex parse error:
    (
    ^
error: unclosed group
```

## Values of the matches

`--show-values` (`-V`) prints each match with its whole value, password included, followed by an empty line:

```console
$ pasejo secret grep --show-values 'url: https://'
web/example:
hunter2
login: alice
url: https://example.com

```

The output then holds the secrets in clear text, so keep it out of logs, terminal recordings and shared screens. Without the flag, only names are printed. To read one line or one field of a single match, [show the secret](how-to-show-secret.md) with `--line` or `--field`.
