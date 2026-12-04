---
title: "Serve secrets to systemd units as credentials"
description: "Hand a secret to a systemd service through LoadCredential= so the service never runs pasejo itself."
weight: 12
---

`pasejo systemd-credential serve` hands secrets to systemd services as [credentials](https://systemd.io/CREDENTIALS/). A service names a pasejo socket in `LoadCredential=`, its service manager fetches the secret when the service starts, and the service reads it as a file in its credentials directory. The service needs no identity, no store and no pasejo binary of its own. A socket unit starts one `serve` instance per request, and `serve` answers only units and credentials listed in the configuration, after asking the kernel which unit the requesting process really runs in. A refused request makes the service fail to start. The command runs on Linux only and arrived with release 2026.12.4; its command reference is [`pasejo systemd-credential`](https://github.com/metio/pasejo/blob/2026.12.4/docs/commands/pasejo-cmd-systemd-credential.md) in that release.

The checks keep one service from loading another service's credentials. They do not protect a secret from an unsandboxed process running as the same user, as [the threat model](#threat-model) below explains.

## Requirements

- Linux 6.5 or later. `serve` identifies the connected process through `SO_PEERPIDFD`, and on an older kernel it refuses every request.
- The unified control group hierarchy (cgroup v2), from which `serve` reads the unit a process runs in.
- A store file. Stores on a pasejo server are refused.
- An identity that decrypts the store without anybody typing a passphrase, see [Identities](#identities).

On other operating systems the subcommand exists, but it exits with the error "systemd credentials can only be served on Linux."

## The socket and the serve unit

`serve` answers one connection, which it receives on standard input. Run it from a socket unit with `Accept=yes`, so that every connection starts one instance of a template service with `StandardInput=socket`. pasejo's repository carries such a pair for a user's service manager, [`pasejo-credentials.socket`](https://github.com/metio/pasejo/blob/2026.12.4/dev/systemd/pasejo-credentials.socket) and [`pasejo-credentials@.service`](https://github.com/metio/pasejo/blob/2026.12.4/dev/systemd/pasejo-credentials@.service). The socket unit listens below the user's runtime directory:

```ini
[Unit]
Description=pasejo: secrets for systemd units as credentials

[Socket]
ListenStream=%t/pasejo/credentials.sock
SocketMode=0600
DirectoryMode=0700
Accept=yes
MaxConnections=16

[Install]
WantedBy=sockets.target
```

The service unit runs `serve`, sends its output to the journal and sandboxes it. The essential part looks like this; the file in the repository adds a longer list of hardening settings:

```ini
[Unit]
Description=pasejo: answer one systemd credential request
CollectMode=inactive-or-failed

[Service]
ExecStart=%h/.local/bin/pasejo systemd-credential serve
Environment="PATH=%h/.local/bin:/usr/bin"
StandardInput=socket
StandardOutput=journal
StandardError=journal
UMask=0077
ProtectSystem=strict
ProtectHome=read-only
ReadWritePaths=%h/.local/share/pasejo
```

Copy both files into `~/.config/systemd/user/` and adjust the service: the path of `pasejo`, the `PATH` on which age plugins are found, and `ReadWritePaths=`, which must name the directory holding your store files, because reading a store takes the lock file beside it. Then enable the socket:

```shell
systemctl --user daemon-reload
systemctl --user enable --now pasejo-credentials.socket
```

Standard output and standard error must go to the journal. With `StandardInput=socket` they otherwise inherit the connection, and a log line would become part of the credential. `serve` refuses the request when either of them is the connection, before it logs anything.

`serve` reads the same configuration file as every other pasejo command, `~/.config/pasejo/config.toml` unless `PASEJO_CONFIG` names another. Set `PASEJO_CONFIG` in the service unit with `Environment=` when the configuration lives elsewhere.

## The allowlist

`serve` answers only the pairs of unit and credential listed in the configuration file. Each `[[systemd_credentials]]` entry names the unit, the credential, and the store and secret the credential is read from:

```toml
[[systemd_credentials]]
unit = "report.service"
credential = "api-token"
store = "services"
secret = "report/api-token"
```

`unit` and `credential` are compared byte for byte, so the unit's type suffix belongs in `unit`. An entry needs all four fields and refuses unknown ones, so a misspelt field makes the configuration fail to load instead of widening what a service receives. pasejo does not yet refuse on the socket when its configuration fails to load: `serve` then exits without sending a refusal, and systemd starts the service with an empty credential. Run any pasejo command, such as `pasejo store list`, after editing the file to see that it still loads. When two entries name the same unit and credential, `serve` refuses that pair. The service receives the whole secret, every line of it, byte for byte; an empty secret is refused, because the service could not tell it from a missing one.

The allowlist is part of the configuration file, which every pasejo command running as the same user may rewrite.

## A service that loads a credential

The consuming service names the credential and the socket in `LoadCredential=`. The credential's name must match the `credential` of its allowlist entry, and the unit's own name must match `unit`. This user service hands the token from the entry above to a program on its standard input:

```ini
[Unit]
Description=Send the daily report

[Service]
Type=oneshot
LoadCredential=api-token:%t/pasejo/credentials.sock
ExecStart=%h/.local/bin/send-report
```

`send-report` is a short shell script that reads the credential from the service's credentials directory and passes it on, here to a program called `report-client`:

```sh
#!/bin/sh
exec report-client < "$CREDENTIALS_DIRECTORY/api-token"
```

Save the unit as `~/.config/systemd/user/report.service`, make the script executable, and start the service with `systemctl --user start report.service`. When the service starts, its service manager connects to the socket, reads the credential until `serve` closes the connection, and stores it as a file named `api-token` with mode `0400` in the service's credentials directory. That directory is read-only and visible to the service alone. The service finds its path in the environment variable `$CREDENTIALS_DIRECTORY`, and unit files can name it as `%d`, for example `%d/api-token` for a program that reads the token from a file. Neither the script nor `report-client` ever sees pasejo, the store or an identity.

A service that loads several credentials names the socket once per credential, and its service manager opens one connection for each.

## Checks on each request

systemd connects to the socket from an abstract socket address that names the unit and the credential: `@<random>/unit/<unit>/<credential>`. That address is a claim made by whoever connects, so `serve` checks it against the kernel before it reads any store. For every connection, `serve`:

1. parses the unit and the credential from the peer's address, and refuses a peer bound to no abstract address or to one of another shape;
2. obtains the connected process from the kernel through `SO_PEERPIDFD`, which returns a pidfd for it, and refuses a process running as another user than `serve`;
3. reads that process's control group from `/proc/<pid>/cgroup` and refuses the request unless it is the control group of the unit the address names, sitting directly below slices of the same user's service manager (`/user.slice/user-<uid>.slice/user@<uid>.service/…`). Every level between the manager and the unit must be a slice, so a cgroup that a unit with `Delegate=yes` creates below itself cannot pass for another unit. After reading the cgroup, `serve` checks that the pidfd still refers to a running process, so a process that exits during the check and whose process id another process takes over cannot lend that process's cgroup;
4. looks up the unit and credential in the allowlist;
5. decrypts the store and sends the secret, then closes the connection.

The process systemd uses to load a credential sits in the control group of the unit it is starting, which is why the cgroup names the consuming unit. When `serve` runs as root, it judges peers against the system manager's layout instead, where units sit below slices from the root; the example units cover the user's service manager.

## What a refusal does to the start

A refused request makes the consuming service fail at its `CREDENTIALS` step with exit status 243, and the service's command never runs. A connection that systemd 259 reads without data gives the service an empty credential and starts it anyway, so `serve` does not refuse by closing the connection. It sends 4 MiB of `!` bytes instead, more than systemd reads for one credential (1 MiB for `LoadCredential=` in systemd 259, and somewhat more base64 for `LoadCredentialEncrypted=`), so systemd's read fails and the start fails with it. The refusal relies on that size limit; a service manager that read an unlimited amount would store the bytes as the credential.

Once `serve` has loaded its configuration, every reason ends in this refusal: a failed peer check, a pair off the allowlist, an unknown store, a store on a server, a store whose lock another pasejo command holds for more than 5 seconds, a missing or empty secret, or identities that cannot decrypt the store. The reason goes to the journal of the `serve` instance, which exits with status 1:

```shell
journalctl --user --unit 'pasejo-credentials@*'
```

Each credential that `serve` sends is logged there with the unit's name, never with its value. Nobody listening on the socket fails the start as well, because systemd cannot connect.

## Identities

A service start has nobody to type a passphrase, so `serve` reads its identities the way the browser host does:

- **An unencrypted identity file** works unattended. Any process running as your user can read that file too, and with it decrypt the whole store, so give the services' secrets a store of their own instead of serving them from your personal store.
- **A plugin identity**, such as a YubiKey through `age-plugin-yubikey`, works when the plugin needs nothing or asks through pinentry: a request for a PIN or a confirmation opens the program named by `PINENTRY_PROGRAM`, or `pinentry` on the serve unit's `PATH`. Without either, decryption fails and the service fails to start. A YubiKey with a touch policy needs a touch for every credential a service loads, which suits services started while somebody is present and stops unattended starts. [Use YubiKeys](how-to-use-yubikeys.md) explains the setup.
- **Passphrase-protected identity files** and encrypted SSH keys are left out. A store that only such identities decrypt is refused.

`serve` runs no pull hooks, so a service start never waits for the network. Keep the store current with a [user service that pulls at login](how-to-use-pasejo-with-systemd.md) or with your usual [hooks](how-to-use-hooks.md).

## Threat model

The checks keep one service from loading another service's credentials. A compromised service can connect to the socket and name another unit in its address, but the kernel still reports its own control group, so it receives a refusal. A service whose sandbox hides the socket, for example through `ProtectHome=` or `InaccessiblePaths=`, cannot connect at all.

The checks do not protect a secret from a process that runs as the same user without a sandbox. Such a process can move itself into the control group of any of the user's services, connect as that service, and receive what that service receives. It can also read the user's unencrypted identity files and run `pasejo secret show` directly, and it can rewrite the allowlist in the configuration file. Keep secrets that a same-user process must not reach behind an identity that needs a person, such as a YubiKey with a touch policy.
