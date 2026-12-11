---
title: "Use pasejo with secretspec"
description: "Resolve the secrets a secretspec.toml declares from pasejo stores through pasejo provider."
weight: 4
---

[secretspec](https://secretspec.dev) declares the secrets an application needs in a `secretspec.toml` and resolves them from a provider when the application runs. `pasejo provider` is such a provider: once registered, every provider URI starting with `pasejo://` makes secretspec read from your pasejo stores, through the same store lock, pull hooks and identities as `pasejo secret show`. The provider only reads. It speaks secretspec's [Secret Provider Protocol](https://secretspec.dev/reference/provider-protocol) version 1, so it needs secretspec 0.21 or later; the examples below ran with secretspec 0.21.1. The command reference, with every flag, is [`pasejo provider`](../commands/pasejo-cmd-provider.md).

## Registration

secretspec finds external providers through registration files in a per-user `providers.d` directory. `pasejo provider register` writes one for the `pasejo` executable you run it with:

```console
$ pasejo provider register
Registered pasejo with secretspec for pasejo:// provider URIs in /home/demo/.config/secretspec/providers.d/pasejo.secretspec.json
```

The file names the absolute path of the executable and the environment variables secretspec passes on to it:

```json
{
  "executable": "/usr/local/bin/pasejo",
  "environment": [
    "PASEJO_*",
    "PINENTRY_PROGRAM"
  ]
}
```

secretspec starts that executable as `pasejo provider` with only a fixed set of environment variables plus the ones the file lists, so `PASEJO_CONFIG`, `PASEJO_DEFAULT_STORE` and `PINENTRY_PROGRAM` reach pasejo, and other variables of your shell do not. The directory is `$XDG_CONFIG_HOME/secretspec/providers.d` (else `~/.config/secretspec/providers.d`) on Linux, `~/Library/Application Support/SecretSpec/providers.d` on macOS and `%APPDATA%\SecretSpec\providers.d` on Windows. `--print` shows the file without writing it.

Register again after moving or reinstalling `pasejo` to another path, because the file names the path. `--scheme pasejo-work` writes a second registration, `pasejo-work.secretspec.json`, which secretspec selects with `pasejo-work://` URIs. A scheme starts with a lowercase letter and holds only lowercase letters, digits and `-`.

Running `pasejo provider` yourself in a terminal does nothing useful, and pasejo says so:

```console
$ pasejo provider
Error: pasejo provider talks to secretspec over stdin and stdout, and secretspec starts it. Run 'pasejo provider register' once, then select pasejo in secretspec with a pasejo:// provider URI.
```

## Provider URIs

A provider URI selects the store and the layout pasejo reads from:

```text
pasejo://[STORE][?template=TEMPLATE&offline=true]
```

- `STORE` is the name of a registered pasejo store, matched regardless of case. Without it, pasejo's default store applies. Percent-encode characters a URI cannot hold, for example `pasejo://my%20store`. A store name holding `/` cannot be named in the URI.
- `template` is the secret path of a secret without a `ref`. `{project}`, `{profile}` and `{key}` stand for the project name from `secretspec.toml`, the profile and the secret's name. The default is `secretspec/{project}/{profile}/{key}`, the layout secretspec's `pass` and `gopass` providers use. A template must contain `{key}`. The option value is percent-decoded, so the braces may also be written as `%7B` and `%7D`.
- `offline=true` skips the pull hooks of store files. Stores on a pasejo server are read from the server either way.

pasejo refuses a URI naming a store that is not registered, an option other than these two, an option given twice, an `offline` value other than `true` or `false`, and a template without `{key}`. secretspec then reports `invalid params`.

Pass the URI for one command with `--provider`, or give it a name in the `[providers]` table of `secretspec.toml` and list that name on the secrets that use it:

```toml
[project]
name = "payments"
revision = "1.0"

[providers]
team = "pasejo://work"

[profiles.production]
DATABASE_PASSWORD = { description = "Production database password", providers = ["team"] }
DB_USER = { description = "Database user", ref = { item = "db/prod", field = "username" }, providers = ["team"] }
```

```console
$ secretspec check --profile production
Checking secrets in payments (profile: production)...

✓ DATABASE_PASSWORD - Production database password
✓ DB_USER - Database user

Summary: 2 found, 0 missing
$ secretspec run --profile production -- sh -c 'echo "user $DB_USER, password length ${#DATABASE_PASSWORD}"'
user payments, password length 7
```

secretspec also prints a note on its first run that it records secret access in its own audit log; that log is secretspec's, separate from pasejo.

## Secrets without a ref

A secret without a `ref` is read from the secret the template names, in the URI's store, and secretspec receives its first line, where pasejo keeps the password by convention. With the default template, `DATABASE_PASSWORD` of project `payments` and profile `production` is the secret `secretspec/payments/production/DATABASE_PASSWORD`. Add it with pasejo:

```shell
pasejo secret add --store work secretspec/payments/production/DATABASE_PASSWORD
```

With `pasejo://work?template=apps/{profile}/{key}` the same secret is read from `apps/production/DATABASE_PASSWORD` instead.

## Secrets with a ref

A `ref` names an existing secret, so `secretspec.toml` can use the secrets your stores already hold. pasejo understands three coordinates:

| Coordinate | Meaning |
| --- | --- |
| `item` | The secret's path, such as `api/github.com/token`. |
| `field` | The value of a `KEY: value` line of the secret, without surrounding whitespace. `line:N` reads line `N` instead; a negative `N` counts from the end, so `line:-1` is the last line. Without `field`, the first line. |
| `vault` | The store, instead of the one the URI names. |

```toml
[profiles.production]
GITHUB_TOKEN = { description = "GitHub API token", ref = { item = "api/github.com/token" } }
DB_USER = { description = "Database user", ref = { item = "db/prod", field = "username" } }
DEPLOY_KEY = { description = "Deploy key", ref = { item = "ssh/deploy", field = "line:-1", vault = "infra" } }
```

`line:0` and a `line:` without a number are refused with `invalid params`, as are secretspec's `section` and `version` coordinates, which pasejo does not support. Fields are read like `pasejo secret show --field`: a line `username: payments` has the key `username`, the key is compared exactly, and when it repeats, the last field wins.

## Missing secrets

A secret, line or field that does not exist is reported to secretspec as missing, so secretspec's own rules decide what happens next: a fallback provider, a `default`, or an error for a `required` secret. For a secret not yet in the store, `secretspec check` and `secretspec get` show:

```console
$ secretspec check --provider pasejo://work --profile production
Checking secrets in payments (profile: production)...

✗ API_TOKEN - Token not yet in the store (required)
✓ DATABASE_PASSWORD - Production database password
✓ DB_USER - Database user
✓ DEPLOY_KEY - Last line of the deploy key

Summary: 3 found, 1 missing
Error:   × Failed to check secrets
  ╰─▶ Secret 'API_TOKEN' is required but not set
$ secretspec get API_TOKEN --provider pasejo://work --profile production
Error:   × Failed to get secret
  ╰─▶ Secret 'API_TOKEN' not found
```

Every other failure, such as a store that cannot be decrypted, fails the read with an error instead.

## Read-only provider

pasejo never writes to a store on secretspec's behalf. `secretspec set` is refused, and values secretspec generates or asks you for are not stored in pasejo:

```console
$ secretspec set API_TOKEN abc --provider pasejo://work --profile production
Error:   × Failed to set secret
  ╰─▶ Provider operation failed: external provider 'pasejo' does not support
      provider.set
```

Add and change the secrets with pasejo itself, for example `pasejo secret add` or `pasejo secret edit`, at the path the template or the `ref` names.

## Identities, pinentry and passphrases

secretspec can ask for several secrets in one request, and pasejo then decrypts each store once for all of them, which matters for hardware keys that ask for a touch per decryption.

The provider has no terminal, because its stdin and stdout carry the protocol. That limits the identities it can use:

- **An unencrypted identity file** works without interaction.
- **A plugin identity**, such as a YubiKey through `age-plugin-yubikey`, works when the plugin needs nothing or asks for a PIN or a confirmation, which the provider shows through the program named by `PINENTRY_PROGRAM`, else `pinentry` on `PATH`. The registration passes `PINENTRY_PROGRAM` on, so set it in the environment you run secretspec from. [Use YubiKeys](../clients/cli/how-to-use-yubikeys.md) explains the setup.
- **Passphrase-protected identity files** and encrypted SSH keys are left out. A store that only such identities decrypt fails with secretspec's `interaction_required` error, and so does an age plugin that fails.

Identities that do not match the store's recipients, and an organization policy refusing the read of a store on a server, fail with `permission_denied`.

## Troubleshooting

secretspec receives only the kind of a failure from pasejo, never pasejo's message, because the protocol forbids passing on text that names secrets, stores or paths. pasejo also writes no log output while it serves. When a read fails, run the same read with pasejo, which shows the full error:

```shell
pasejo secret show --store work secretspec/payments/production/DATABASE_PASSWORD
pasejo secret show --store work --field username db/prod
```

- **`Provider backend 'pasejo' not found`**: no registration exists for the URI's scheme. Run `pasejo provider register`, with `--scheme` for a scheme other than `pasejo`.
- **`provider endpoint directory is group- or world-writable`**: secretspec refuses a registration in a directory others may write to. `pasejo provider register` creates missing directories with your umask, so a umask of `002` leaves them group-writable. Remove the write permission from the directory and its parents, for example `chmod go-w ~/.config ~/.config/secretspec ~/.config/secretspec/providers.d` on Linux.
- **`Provider protocol error: invalid params`**: the URI names an unknown store or option, the template lacks `{key}`, or a `ref` uses `line:0`, `line:` without a number, `section` or `version`. Compare the store name with `pasejo store list`.
- **`interaction_required`**: only a passphrase-protected identity opens the store, or an age plugin failed. Give the store an unencrypted or plugin-backed identity, and set `PINENTRY_PROGRAM` for plugins that ask for a PIN.
- **`permission_denied`**: none of the configured identities matches the store's recipients, or a policy refused the read.
- **A secret reported as missing although it exists**: the template or the `ref` names another path, line or field than the one in the store. With the default template, check the project name in `secretspec.toml` and the profile you passed.
- **The provider stopped working after reinstalling pasejo**: the registration still names the old path. Run `pasejo provider register` again.
