---
title: "Use pasejo as the desktop's Secret Service"
description: "Keep the passwords of desktop applications in a pasejo store instead of GNOME Keyring or KWallet."
weight: 19
aliases:
  - /guides/how-to-use-pasejo-as-secret-service/
---

`pasejo secret-service` serves store files to desktop applications as the [freedesktop Secret Service](https://specifications.freedesktop.org/secret-service/), the D-Bus interface that GNOME Keyring and KWallet implement and that libsecret, `secret-tool`, Python's `secretstorage`, Chromium, Evolution and many other programs use to keep passwords. Their passwords then live in an age-encrypted store that you sync, back up and share like any other. The service runs on Linux only; its command reference is [`pasejo secret-service`](../../commands/pasejo-cmd-secret-service.md).

Every program running as your user can read every item of an unlocked collection over D-Bus, as with GNOME Keyring. Export a dedicated store that holds only application passwords, and keep stores with anything more valuable out of the configuration.

## A store for application passwords

Nothing is exported until it is listed in the configuration, and there is no setting that exports every store. A dedicated store keeps what desktop applications can reach apart from your other secrets:

```shell
pasejo store add --name desktop --path ~/.local/share/pasejo/stores/desktop
pasejo identity add --store desktop --file ~/.config/age/desktop.key
pasejo recipient add --store desktop --file ~/.config/age/desktop.pub
```

[Add a store](how-to-add-store.md), [add an identity](how-to-add-identity.md) and [add a recipient](how-to-add-recipient.md) explain these steps. A `prefix` can instead limit a collection to part of an existing store, for example `apps/`; applications then see and create secrets only below it, while the rest of the store stays invisible to them. The decrypted store is held in the service's memory either way, so a dedicated store is the stronger separation.

Only store files can be exported. A store on a pasejo server is refused when the service starts.

## Configuration

List each exported store as one `[[secret_service.collections]]` entry in the configuration file (`~/.config/pasejo/config.toml` unless `PASEJO_CONFIG` names another), and name the collection applications put new passwords into as `default`:

```toml
[secret_service]
default = "desktop"

[[secret_service.collections]]
store = "desktop"
label = "Desktop"
```

Every listed store becomes one collection, labelled with `label` or the store's name. The service refuses to start when the table lists no store, when `default` is missing or names a store that is not listed, or when a store is listed twice. Besides the listed stores, the service keeps a `session` collection in memory only, which applications use for values that should not outlive the login session.

Items created through the Secret Service get names such as `org.gnome.Evolution/mail-3f9a1c`, built from the application's schema, its label and a random suffix, below the collection's prefix. Their labels, attributes and content types are kept in the store, encrypted with it, and `pasejo secret show` reads their values like any other secret. Secrets written with `pasejo secret add` appear as items labelled with their name. Writes take the store lock like every other pasejo command, so the service and the CLI never overwrite each other's changes.

A store that holds items created by the Secret Service is written in store format 2. pasejo releases that predate store format 2 refuse to read such a store, so update pasejo on every machine that shares it before applications write to it.

## Unlocking and locking

A collection starts locked. It unlocks when an application calls `Unlock`, when a search reaches it, or when the service starts if `unlock_at_start` is set. Unlocking runs the store's pull hooks and decrypts the store with its identities; the decrypted store then stays in memory until the collection locks again. When the store file changes underneath, for example through `pasejo secret add` or a pull, the service decrypts it again the next time it is used. Changes made through the service run the push hooks once after a burst of writes, 30 seconds after the last one unless `push_debounce_seconds` in `[secret_service]` says otherwise, and pending pushes run before the service exits.

The service never asks for a passphrase. Passphrase-protected identity files and encrypted SSH keys are skipped, so a store needs an unencrypted identity file or a plugin-backed identity such as a YubiKey. A plugin that asks for a PIN or a confirmation asks through pinentry, the program named by `PINENTRY_PROGRAM` or `pinentry` on the `PATH`; without either, the unlock fails and the collection stays locked.

Each collection takes these settings:

| Setting | Default | Effect |
|---|---|---|
| `unlock_at_start` | `false` | Decrypt the store as soon as the service starts. |
| `lock_after_seconds` | 900 | Lock after that many seconds without use; `0` never locks for idleness. Falls back to `lock_after_seconds` in `[secret_service]`. |
| `lock_on_screen_lock` | `true` | Lock when logind reports that the session locks its screen or that the system goes to sleep. |
| `unlock_on_search` | `true` | Let a search unlock a locked collection on the spot instead of finding nothing. |

libsecret and most applications search first and never call `Unlock`, so with `unlock_on_search = false` they find nothing until something else unlocks the collection. A search that has to wait for a touch or a PIN may also take longer than the application is willing to wait; `unlock_at_start` avoids that for identities that need no interaction.

## Unattended unlock with a YubiKey

A YubiKey identity generated with `age-plugin-yubikey --generate --touch-policy never --pin-policy never` decrypts without a touch or a PIN as long as the key is plugged in, so the service can unlock a store with nobody at the desk. This suits services that read their credentials in the background, such as a mail client syncing overnight. A store meant for that use unlocks at start and stays unlocked:

```toml
[[secret_service.collections]]
store = "background"
unlock_at_start = true
lock_after_seconds = 0
lock_on_screen_lock = false
```

The cost is what such an identity exposes to other processes. A same-user program can read every item of the store whenever the key is plugged in, and nothing tells you at that moment: with no touch and no PIN, locking the collection does not stop it either, because a search or an `Unlock` call from that program unlocks the collection again without any dialog. Use such an identity only for a low-security store whose contents you would accept every program of your user reading. Keep valuable stores on an identity with the touch policy `always` and the default settings, so every unlock after an idle period, a screen lock or sleep needs a touch. [Use YubiKeys](how-to-use-yubikeys.md) describes the touch and PIN policies, and the release log below is the record of which process read what.

A store that holds no classic recipient yet takes one, such as an `age1yubikey1…` recipient, only with `pasejo recipient add --allow-classic`. age-plugin-yubikey 0.6.0 and later generate post-quantum `age1tagpq1…` recipients, which need no flag.

## Starting the service

`pasejo secret-service install` writes two files and enables neither:

- `~/.local/share/dbus-1/services/org.freedesktop.secrets.service`, a D-Bus activation file that starts the service when the first application asks for the Secret Service.
- `~/.config/systemd/user/pasejo-secret-service.service`, a systemd user unit of `Type=dbus` that is part of `graphical-session.target` and, once enabled, starts the service with the graphical session.

```shell
pasejo secret-service install --pinentry /usr/bin/pinentry-gnome3
systemctl --user daemon-reload
systemctl --user enable --now pasejo-secret-service.service
```

Both files run `pasejo secret-service serve` with the binary that ran `install`, or the one `--binary` names. `--pinentry` writes `PINENTRY_PROGRAM` into the unit, and `PASEJO_CONFIG` and `PASEJO_DATA_DIR` are written into it when they are set while `install` runs. `--print` prints both files instead of writing them. The unit runs with the systemd user manager's environment instead of your shell's, so age plugins such as `age-plugin-yubikey` have to be on the `PATH` that `systemctl --user show-environment` prints.

The unit sandboxes the service with systemd: it gets a private `/tmp`, the file system is read-only to it (`ProtectSystem=strict`), and it may write only to the directories `ReadWritePaths=` names. `install` computes those from the configuration it reads: pasejo's data directory, the directory of each file store, or the Git work tree around it when the store sits in one, so that pull and push hooks can update the repository, and the cache directory of each remote store. Run `pasejo secret-service install` again, followed by `systemctl --user daemon-reload` and a restart of the service, after you register a store in a new directory or move the data directory; until then the service cannot write there and a write to that store fails. The service also marks its process as not dumpable, so other programs of your user cannot attach a debugger to it or read its memory through `/proc`, and it leaves no core dump.

## Replacing GNOME Keyring or KWallet

Only one program can own the name `org.freedesktop.secrets` on the session bus. `pasejo secret-service serve` refuses to start while another program owns it and names that program in the error. With `--replace` it takes the name over instead, which works only when the current owner allows replacement; an owner that does not is named in the error and has to be stopped first. pasejo itself allows replacement, and when another program takes the name over, the service exits.

```shell
busctl --user status org.freedesktop.secrets
```

This prints the process that owns the name, with its command line. To stop the desktop from starting its own Secret Service again at the next login, disable whatever starts that process; what that is depends on the desktop, its version and the distribution. On Fedora 44 with gnome-keyring 50.0, for example, the secrets component is started by the XDG autostart entry `/etc/xdg/autostart/gnome-keyring-secrets.desktop` in GNOME sessions, and by `pam_gnome_keyring.so auto_start` in the PAM configuration of display managers such as SDDM. A file of the same name in `~/.config/autostart` that contains `Hidden=true` disables an autostart entry for your user; the PAM configuration is system-wide.

Passwords already in GNOME Keyring or KWallet are not moved over. Store them again through the application or with `secret-tool`.

## Release log

Every value the service hands to an application, and every item it creates, changes or deletes, is recorded in a local release log before it happens, and an access that cannot be recorded is refused. Values are never written to the log. `pasejo secret-service log` prints it with the time in UTC, the action, the store, the secret, the item's label and the process that asked, with its executable, process ID and bus name:

```console
$ pasejo secret-service log
Time	Action	Store	Secret	Label	Process
2026-12-03T08:15:00Z	read	desktop	org.freedesktop.Secret.Generic/mail-0a1b2c	Mail	/usr/bin/evolution (4242, :1.42)
```

The log is `secret-service-releases.jsonl` in pasejo's data directory, `~/.local/share/pasejo` unless `PASEJO_DATA_DIR` names another. A file that would grow beyond 1 MiB is renamed to `secret-service-releases.jsonl.1`, replacing the previous one, and `log` reads both. The log is written after the fact and stops nothing; it tells you afterwards which program read which password, including reads you did not expect.

## Checking the setup

```shell
secret-tool store --label="Test" service example
secret-tool lookup service example
pasejo secret-service log
pasejo secret list --store desktop
```

`secret-tool store` reads the value from standard input and creates an item in the default collection. The lookup prints it back, and the log shows the `create` and the `read` by `secret-tool`. The item is an ordinary secret of the store, so `pasejo secret list` shows its name.
