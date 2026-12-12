---
title: "breto"
description: "Give the commands breto run starts secrets from a pasejo store, per project, per command or per profile, without them ever reaching the interactive shell."
weight: 6
---

[breto](https://github.com/metio/breto) sets up project environments: `breto env` and its shell hook put a project's tools first on `PATH` and set the variables its `.breto.edn` declares, and `breto run` starts the commands the project defines. A variable in `:env` holds either a string or a secret, and a secret whose source is a command can read its value from a pasejo store through [`pasejo secret show`](../commands/pasejo-cmd-secret.md). Only `breto run` fetches secrets, for the commands it starts, so they never land in the interactive shell. Secrets in `:env` need breto 2026.12.11103906 or later.

## Configuration

A secret is a map with one key that names its source. The `:command` source runs a program and takes the first line it prints, which is the password by pasejo's convention:

```clojure
{:env {"TF_VAR_state_passphrase" {:command ["pasejo" "secret" "show" "infrastructure/tofu-state-passphrase"]}}
 :commands {"plan" {:run ["tofu" "plan"]}
            "apply" {:run ["tofu" "apply"]
                     :depends ["plan"]
                     :env {"DB_USER" {:command ["pasejo" "secret" "show" "--store" "work" "--field" "username" "db/prod"]}
                           "DB_PASSWORD" {:command ["pasejo" "secret" "show" "--store" "work" "db/prod"]}}}}}
```

`breto run plan` starts `tofu plan` with `TF_VAR_state_passphrase` set, and `breto run apply` runs `plan` first and then `tofu apply` with the database credentials as well. The command is a vector of a program and its arguments and runs without a shell. `pasejo secret show` selects what it prints with the usual flags:

- `--store NAME` reads from that store instead of the default one.
- `--field KEY` prints the value of a `KEY: value` line of the secret, and fails when the secret has no such line.
- `--line N` prints one line. A line outside the secret prints nothing and exits 0; breto refuses that empty value, so the command does not start.

breto takes only the first line of the output, so a secret without `--line` or `--field` yields its password. The same `:env` may be set in a project file, in a group shared by several projects, in a profile option and on a single command. Templates such as `{project}` render inside a secret as in any other value.

The other sources serve the same variables without pasejo: `{:env "NAME"}` copies a variable of the environment `breto run` started in, `{:file "PATH"}` reads the first line of a file, and `{:credential "NAME"}` reads a systemd credential, such as one that [`pasejo systemd-credential serve`](../clients/cli/how-to-serve-secrets-to-systemd-units.md) hands to a service.

## Profiles

A profile switches a project between sets of variables, such as the Kubernetes clusters it deploys to. The `:env` of a profile option may hold secrets, so selecting the option switches the token together with the endpoint:

```clojure
{:profiles {"kube" {"staging" {:env {"KUBE_SERVER" "https://staging.example.org:6443"
                                     "KUBE_TOKEN" {:command ["pasejo" "secret" "show" "kube/staging"]}}}
                    "prod" {:confirm true
                            :env {"KUBE_SERVER" "https://prod.example.org:6443"
                                  "KUBE_TOKEN" {:command ["pasejo" "secret" "show" "kube/prod"]}}}}}}
```

After `breto profile kube staging`, every command `breto run` starts gets the staging token, and `breto env` sets `KUBE_SERVER` but leaves `KUBE_TOKEN` unset. Profile options in the user's breto configuration apply to every project, which keeps references to a personal store out of files that are committed.

## When breto fetches a secret

`breto run` fetches the secrets of the command it runs and of the commands in its `:depends`, just before the first command that needs each one starts. A command that fails stops the run before the secrets of later commands are fetched, and the secrets of commands outside the run are never fetched. Each distinct secret is fetched at most once per run, so `plan` and `apply` above share one `pasejo` call for `TF_VAR_state_passphrase`. The values stay in breto's memory for the run and in the environment of the commands it starts; breto writes none to a file and logs none.

A variable that already has a non-empty value in the environment `breto run` started in keeps that value, and pasejo is not asked. A script that has read the credentials once can export them and call `breto run` several times without decrypting the store again. An unset or empty variable is fetched as usual, and a plain string in `:env` still replaces the variable the command would inherit.

A secret that cannot be fetched stops the run before the command that needs it starts. That happens when `pasejo` exits with a code other than 0, runs longer than 60 seconds or prints an empty or blank first line. The error names the variable and the cause, never the value or anything pasejo printed on stdout.

## Why breto env never carries secrets

`breto env` prints shell code that the shell hook evaluates whenever the shell enters the project. A secret set there would stay in the interactive shell for as long as it runs, be inherited by every program started from it, including editors, language servers and build tools that have no use for it, and be readable from `/proc/<pid>/environ` by other processes of the same user on Linux. Fetching it at every directory change would also prompt for hardware keys and passphrases when nothing needs a secret.

`breto env` and the shell hook therefore never fetch a secret. They leave each variable that holds one unset, say once on stderr that `breto run` supplies it, and keep it out of the `BRETO_*` variables. A secret reaches only the command that needs it, for as long as that command runs, the way [`pasejo exec`](../clients/cli/how-to-run-commands-with-secrets.md) scopes its values.

## Hardware keys and passphrases

breto runs `pasejo` with the terminal's stderr, so pasejo asks for YubiKey PINs, touch confirmations and identity passphrases on the terminal as it does when run by hand. Each distinct secret is a separate `pasejo secret show`, and each decrypts the store, so a command with three secrets from a store behind a YubiKey asks for three touches. The 60-second limit covers each of them.

A command that needs several secrets from one store can decrypt it once by starting `pasejo exec` itself instead, which also replaces the values in captured output:

```clojure
{:commands {"deploy" {:run ["pasejo" "exec" "--store" "work"
                            "--env-field" "DB_USER=db/prod=username"
                            "--env" "DB_PASSWORD=db/prod"
                            "--" "./deploy.sh"]}}}
```

[Run commands with secrets](../clients/cli/how-to-run-commands-with-secrets.md) describes `pasejo exec` and its redaction, and [Use YubiKeys](../clients/cli/how-to-use-yubikeys.md) describes how pasejo asks for a hardware key.
