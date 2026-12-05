---
title: "Machine sign-in"
description: "Sign CI jobs, servers and pasejo-bridge in to pasejo-server with workload tokens from a file or a command."
weight: 4
---

A machine signs in to pasejo-server with a workload token: a JWT that a platform issues to the machine, such as a Kubernetes service-account token, a GitHub Actions OIDC token or a cloud instance's identity token. The server verifies the token against an issuer it is configured to trust and maps the token's subject to a machine user, so a machine needs no account at your identity provider and no stored password. The pasejo CLI and pasejo-bridge read the token either from a file or from the output of a command, and fetch a new one whenever their session expires.

## Issuers on the server

Each `[[workload]]` table of the server's configuration trusts one issuer. The server picks the table whose `issuer` equals the token's `iss` claim, checks the signature against the issuer's keys, requires the claims `iss`, `aud`, `sub` and `exp`, and checks that `aud` matches `audience` (`pasejo-server` unless set). The first rule whose `subject` matches the token's `sub` names the machine user; a `subject` ending in `*` matches every subject with that prefix. A token without a matching rule is refused and recorded in the audit trail.

```toml
# A Kubernetes cluster, with the keys from `kubectl get --raw /openid/v1/jwks`
[[workload]]
issuer = "https://kubernetes.default.svc.cluster.local"
jwks_file = "/etc/pasejo-server/cluster-1-jwks.json"
rules = [{ subject = "system:serviceaccount:pasejo:pasejo-bridge", machine = "cluster-1" }]

# GitHub Actions, for workflows of one repository
[[workload]]
issuer = "https://token.actions.githubusercontent.com"
jwks_url = "https://token.actions.githubusercontent.com/.well-known/jwks"
rules = [{ subject = "repo:example/deploy:environment:production", machine = "deploy" }]

# Google Cloud service accounts, matched by their numeric unique ID
[[workload]]
issuer = "https://accounts.google.com"
jwks_url = "https://www.googleapis.com/oauth2/v3/certs"
rules = [{ subject = "107517467455664443765", machine = "batch" }]
```

Each issuer needs exactly one of `jwks_url` and `jwks_file`, and at least one rule. Write the cluster's actual issuer, which `kubectl get --raw /.well-known/openid-configuration` prints, since it differs between distributions. A machine user signs in as `machine:<name>`, and organizations treat it like a person: an admin gives it a role, approves its device and grants it stores.

## Tokens from a file

`pasejo server login URL --workload-token FILE` registers the installation as a machine device and signs in with the JWT in `FILE`. pasejo trims the file's content and reads the file again whenever the session expires, so a token that the platform rotates in place keeps working. A Kubernetes projected service-account token is the usual case:

```yaml
volumes:
  - name: pasejo-token
    projected:
      sources:
        - serviceAccountToken:
            audience: pasejo-server
            expirationSeconds: 3600
            path: token
```

```sh
pasejo server login https://pasejo.example --workload-token /var/run/secrets/pasejo/token
```

## Tokens from a command

`pasejo server login URL --workload-token-command COMMAND` signs in with the JWT that a command prints, for tokens that a program fetches on demand. pasejo splits `COMMAND` into a program and its arguments with shell quoting rules and runs the program directly, without a shell:

- Pipes, redirections, globs and variables in `COMMAND` are not expanded when the command runs. Variables your own shell expands while you type the `server login` line are stored expanded. Wrap the command in `sh -c '…'`, or put it in a script, when it needs a pipe.
- The program inherits pasejo's environment, its standard input is closed and its standard error passes through to pasejo's.
- The token is the program's standard output with surrounding whitespace removed. pasejo reads at most 1 MiB of it.
- The sign-in fails when the program cannot be started, exits unsuccessfully or through a signal, prints nothing but whitespace, prints bytes that are not UTF-8, or runs longer than 60 seconds, after which pasejo kills it. The error names the program.
- pasejo keeps the token in memory only and never writes it to a file. The session the server returns is stored in the data directory, as for any device.
- pasejo runs the command once per sign-in and again only when the stored session has expired, not on every command.

`--workload-token` and `--workload-token-command` exclude each other. Passing either one to `server login` for a server that is already registered replaces the other, and a registration that names both is refused until one is removed. The registration keeps the split command in the `workload_token_command` list of its `[[servers]]` table.

### Google Cloud

On a Google Cloud instance, the metadata server prints an identity token for the instance's service account:

```sh
pasejo server login https://pasejo.example --workload-token-command \
  "curl -fsS -H 'Metadata-Flavor: Google' 'http://metadata/computeMetadata/v1/instance/service-accounts/default/identity?audience=pasejo-server'"
```

Where `gcloud` is signed in as a service account, `gcloud auth print-identity-token --audiences=pasejo-server` prints an identity token for that account with the given audience.

### GitHub Actions

A GitHub Actions job with the `id-token: write` permission can ask GitHub's OIDC provider for a token with the audience `pasejo-server`. The provider answers with JSON, so a small script extracts the `value` field:

```sh
#!/bin/sh
# pasejo-github-token: prints a GitHub Actions OIDC token for pasejo-server
set -eu
curl -fsS -H "Authorization: bearer ${ACTIONS_ID_TOKEN_REQUEST_TOKEN}" \
  "${ACTIONS_ID_TOKEN_REQUEST_URL}&audience=pasejo-server" | jq -r .value
```

```yaml
permissions:
  id-token: write
  contents: read
jobs:
  deploy:
    runs-on: ubuntu-latest
    environment: production
    steps:
      - uses: actions/checkout@v7
      - run: pasejo server login https://pasejo.example --workload-token-command "${GITHUB_WORKSPACE}/scripts/pasejo-github-token"
```

The token's subject names the repository and the branch, environment or pull request the job runs for, which the server's rules match. A runner starts without pasejo's configuration and data directory, so every job registers a new device that an admin would have to approve. Restoring a configuration, data directory and age identity of an approved device from the repository's secrets avoids that; this workflow has not been tested end to end.

### OAuth client credentials

An identity provider that issues JWT access tokens through the OAuth client-credentials grant serves machines that run outside any platform with its own identity. An OAuth client such as [ortie](https://github.com/pimalaya/ortie) obtains the token and prints it: with an account configured with `grant = "client-credentials"`, `ortie -a pasejo token show` prints the access token alone and fetches a new one when the stored one has expired.

```sh
pasejo server login https://pasejo.example --workload-token-command "ortie -a pasejo token show"
```

The access token has to be a JWT that carries `iss`, `sub`, `exp` and an `aud` matching the server's `audience`, signed with a key the issuer publishes as JWKS. Providers differ in whether their client-credentials tokens meet this and in which `sub` they use, so check a decoded token before writing the server's rule. ortie keeps the token through its own storage commands, which pasejo does not control.

## pasejo-bridge

The [External Secrets bridge](../integrations/external-secrets.md) takes the same two sources in its configuration, and names exactly one of them. `workload_token_file` is the projected service-account token shown above. `workload_token_command` is the program followed by its arguments as a list, which the bridge runs as described for the CLI: without a shell, with the trimmed standard output as the token, killed after 60 seconds, and again whenever its session expires.

```toml
server = "https://pasejo.example"
org = "<organization identifier>"
genesis = "<genesis hash>"
device_file = "/etc/pasejo-bridge/device/device.json"
workload_token_command = ["gcloud", "auth", "print-identity-token", "--audiences=pasejo-server"]
label = "cluster-1"

[[credentials]]
tenant = "team-a"
token_sha256 = "..."
```

While the command fails, the bridge answers reads with 503, so external-secrets-operator retries and deletes no Secret. The bridge image carries neither a shell nor `curl` or `gcloud`, so a token command needs an image that adds the program it runs.

## Admitting a machine

A machine device joins an organization like any device, and an admin admits it by its machine user:

```sh
# on the machine
pasejo org join https://pasejo.example <organization identifier> --fingerprint "<organization fingerprint>"

# as an admin
pasejo org role machine:deploy member
pasejo org approve <device> --fingerprint "<device fingerprint>"
pasejo store grant machine:deploy reader --store prod
```

Only the command line assigns the role and grants the store. The approval also works in the [browser console](../clients/console/everyday-use.md#pending-actions): type the device fingerprint into the machine's approval on the Pending actions tab and choose **Approve**.

The machine needs an age identity, because store keys are wrapped to the recipient it registered with `server login`. Organization policies on key protection and attestation exempt machine users.
