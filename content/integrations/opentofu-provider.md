---
title: "OpenTofu provider"
description: "Read secrets from pasejo stores in OpenTofu and Terraform configurations through the pasejo provider, with an ephemeral resource that keeps them out of the state."
weight: 5
---

The provider [terraform-provider-pasejo](https://github.com/metio/terraform-provider-pasejo) reads values from secrets in pasejo stores into OpenTofu and Terraform configurations. It runs [`pasejo secret resolve`](../commands/pasejo-cmd-secret.md) on the machine that runs OpenTofu, so the stores, identities and hooks of that machine's pasejo configuration apply, and every read takes the store's lock and runs its pull hooks like any other pasejo command.

The provider offers `pasejo_secret` in two forms. The ephemeral resource reads a value that never reaches the state or the plan, and suits nearly every use. The data source reads a value that OpenTofu writes to the state in plain text, for the few arguments that cannot take an ephemeral value.

## Requirements

- OpenTofu 1.11 or later for the ephemeral resource and write-only attributes; Terraform has both since 1.11.
- A `pasejo` executable with `secret resolve`, which pasejo 2026.11.19 introduced. pasejo 2026.12.11 or later asks for YubiKey PINs and identity passphrases through pinentry, see [Hardware keys and passphrases](#hardware-keys-and-passphrases).
- A pasejo configuration on that machine that names the stores to read and an identity that decrypts them.

## Installation

The provider has no release yet, so OpenTofu cannot install it from a registry. Build it from a checkout with Go:

```sh
git clone https://github.com/metio/terraform-provider-pasejo
cd terraform-provider-pasejo
mkdir -p "$HOME/.local/share/terraform-provider-pasejo"
go build -o "$HOME/.local/share/terraform-provider-pasejo/terraform-provider-pasejo" .
```

Point OpenTofu at the build with a `dev_overrides` block in its CLI configuration, `~/.tofurc` or the file `TF_CLI_CONFIG_FILE` names:

```terraform
provider_installation {
  dev_overrides {
    "registry.opentofu.org/metio/pasejo" = "/home/alice/.local/share/terraform-provider-pasejo"
  }
  direct {}
}
```

OpenTofu then loads the build from that directory and warns about the override on every run; a configuration that uses no other provider needs no `tofu init`. Terraform reads the same block from `~/.terraformrc`, with the address `registry.terraform.io/metio/pasejo`.

Releases are built for the OpenTofu registry and signed with cosign; they carry no GPG signature, which the Terraform registry requires. Once a release is out, the `required_providers` block below installs the provider in OpenTofu without an override.

## Configuration

```terraform
terraform {
  required_providers {
    pasejo = {
      source = "metio/pasejo"
    }
  }
}

provider "pasejo" {
  # All arguments are optional.
  binary = "/usr/local/bin/pasejo"
  config = "/home/alice/.config/pasejo/config.toml"
  store  = "work"
}
```

- `binary`: the pasejo executable, a path or a name looked up on `PATH`. Without it, the provider runs `pasejo`.
- `config`: the pasejo configuration file, passed to pasejo as `PASEJO_CONFIG`. Without it, pasejo reads `PASEJO_CONFIG` from OpenTofu's environment, else its default configuration file.
- `store`: the store of every secret that names none, passed to pasejo as `--store`. Without it, pasejo uses `PASEJO_DEFAULT_STORE`, else the configured default store, else the first store.

## Ephemeral resource and data source

Both forms take the same arguments and return the same `value`:

- `secret` (required): the path of the secret in its store.
- `store`: the store that holds the secret, in place of the provider's store.
- `line`: the line to read, counted from 1; negative lines count from the end, so `-1` is the last line.
- `field`: the value of the line `FIELD: value`. A secret names `line` or `field`, not both. Without either, the first line is read, the password by pasejo's convention.

They differ in where the value goes.

| | Ephemeral resource | Data source |
| --- | --- | --- |
| Block | `ephemeral "pasejo_secret"` | `data "pasejo_secret"` |
| In the state | never | in plain text |
| In the plan | never | hidden, as a sensitive value |
| May be used in | provider blocks, write-only attributes, provisioners, `connection` blocks, ephemeral variables, locals and outputs | any argument |

`sensitive` keeps the data source's value out of the plan and the command output, and nothing more: anyone who can read the state, local or in a remote backend, can read the secret. Prefer the ephemeral resource, and keep the data source for arguments that store the value in the state anyway, such as a password attribute without a write-only form.

### Provider blocks

A provider that needs a token reads it from an ephemeral resource:

```terraform
ephemeral "pasejo_secret" "github_token" {
  secret = "api/github.com/token"
}

provider "github" {
  token = ephemeral.pasejo_secret.github_token.value
}
```

### Write-only attributes

A write-only attribute passes a value to a provider that sets it on the remote object and keeps it out of the state. Such attributes usually end in `_wo` and come with a version attribute: OpenTofu cannot tell whether a value it never stored has changed, so it sends the value again only when the version changes. Raise the version after you change the secret in pasejo.

```terraform
ephemeral "pasejo_secret" "database_password" {
  secret = "db/prod"
}

resource "aws_db_instance" "main" {
  # ...
  username            = "admin"
  password_wo         = ephemeral.pasejo_secret.database_password.value
  password_wo_version = 2
}
```

An ephemeral value in an ordinary resource argument is an error, so a configuration cannot write it to the state by accident.

### Data source

```terraform
# The value is stored in the state in plain text.
data "pasejo_secret" "database_user" {
  secret = "db/prod"
  field  = "username"
}

resource "example_database_user" "app" {
  name = data.pasejo_secret.database_user.value
}
```

## Behavior

Each `pasejo_secret` block runs its own `pasejo secret resolve`, which decrypts the secret's store. OpenTofu opens ephemeral resources in every plan and every apply and reads data sources whenever it refreshes, so `tofu apply` with two ephemeral `pasejo_secret` blocks runs pasejo four times. With a YubiKey identity that asks for a touch, each run asks once.

An ephemeral resource whose arguments are not known yet, because they come from a resource OpenTofu has still to create, is read only once they are known. A missing secret, line or field fails the plan or apply with an error that names the secret and carries pasejo's own message.

## Hardware keys and passphrases

The provider captures pasejo's stderr, so pasejo never sees a terminal and cannot prompt on the one OpenTofu runs in. From pasejo 2026.12.11 on, it asks every question an identity has through pinentry instead: the PIN or touch confirmation of a YubiKey and the passphrase of an encrypted identity file. pasejo starts the program named by `PINENTRY_PROGRAM`, else `pinentry` from `PATH`, and the provider passes OpenTofu's environment on to pasejo, so set the variable where you run `tofu`:

```sh
PINENTRY_PROGRAM=/usr/bin/pinentry-gnome3 tofu apply
```

A dialog closes itself after 30 seconds without an answer. Without a pinentry, plugin identities are refused and encrypted identity files are left out; [Use YubiKeys](../clients/cli/how-to-use-yubikeys.md#programs-that-run-pasejo) describes this for every program that runs pasejo. Older pasejo releases need an identity file without a passphrase.

On a machine that applies configurations unattended, such as a CI runner, nobody answers a prompt: give pasejo an identity that asks nothing, and only access to the stores that machine needs.
