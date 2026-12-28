---
title: "Policies"
description: "Restrict what devices may do with the secrets of an organization's remote stores, and where the organization may be reached from."
weight: 2
---

Organization policies restrict what devices may do with the secrets of an organization's remote stores: copying to the clipboard, printing, exporting, using file stores, how old a client may be and how well a device must protect its keys. Admins set them in the organization's signed membership log, every pasejo client enforces them before it releases a value, and the server enforces the policies that need no client's cooperation. File stores belong to no organization, so the policies do not restrict copying, printing or exporting a file store's secrets, with one exception: while the Android app is signed in to an organization whose `export_allowed` is `false`, it refuses to export its store files in Google Password Manager's format. `file_stores_allowed` decides whether an installation that holds an organization's remote stores may use file stores at all.

## Policy keys

Each key has a default that restricts nothing. A key an organization leaves unset keeps that default.

| Policy | Value | Effect |
|---|---|---|
| `clipboard_allowed` | `true` or `false` | When `false`, `secret show --clip`, `otp show --clip` and copying in the Android app are refused. Machine users are exempt. |
| `clipboard_clear_seconds` | 5 to 3600 | A copied value is cleared after at most this many seconds, whatever the CLI's `clipboard_timeout` or the app asks for. |
| `export_allowed` | `true` or `false` | When `false`, `export bitwarden`, `export google-csv` and `store decrypt` are refused on the organization's stores, and so is copying or moving an entry out of one into a file store or another organization's store (`secret copy`, `secret move`, `otp copy` and `otp move` with `--to-store`). |
| `stdout_reveal_allowed` | `true` or `false` | When `false`, `secret show` refuses to print a value and asks for `--clip`. `otp show`, `exec`, `secret resolve` and machine users are not affected. |
| `file_stores_allowed` | `true` or `false` | When `false`, an installation that holds one of the organization's remote stores refuses to add, open or write file stores, and the Android app refuses its store files. |
| `min_client_version` | a release such as `2026.12.7` | Older clients refuse to release values of the organization's stores and to change the organization, and ask for an upgrade. The server refuses their requests concerning the organization, except reading the membership log and their own enrollment, so they can show why. A build from source reports `1.0.0`, which is older than every release. |
| `key_protection` | `any`, `verified` or `hardware` | The protection a person's device needs before it reads a value or receives store keys; see [Key protection](#key-protection). Machine users are exempt. |
| `unlock_max_seconds` | 10 to 86400 | The Android app locks its stores once they have been open this long. The CLI opens stores for one command at a time. |
| `approval_compare` | `true` or `false` | With manual [device approval](devices.md#fingerprints-and-approval), an approver has to compare the fingerprint the new device shows before approving it. `org approve` always compares it. |

Two organization settings take part in the policy as well: `offline_reads` and `device_approval`, set with `pasejo org settings --offline-reads` and `--device-approval` or on the browser console's [Settings tab](../clients/console/everyday-use.md#settings). The server's operator and a computer's device layer can tighten both, as they can every key above.

### Key protection

A device declares how it protects its identity when it enrolls, and the declaration is a claim the server cannot check. The CLI declares the weakest protection among its global identities: an identity file counts as `hardware` when it holds only age plugin identities, such as those of a YubiKey, as `passphrase` when it is a passphrase-protected age or SSH key, and as `file` otherwise. When it reads a value, the CLI judges the identities of the store it reads the same way.

| `key_protection` | Devices that meet it |
|---|---|
| `any` | every device |
| `verified` | identities protected by a passphrase or kept on a hardware key, and the Android app's sealed and hardware-backed keys |
| `hardware` | identities kept on a hardware key, and the Android app's hardware-backed keys |

Browser console devices never receive a data key and meet every level. The server refuses to enroll a person's device that falls short, and refuses new store key epochs that would give keys to such a device. Devices enrolled before the policy tightened therefore receive no keys of new epochs, and `pasejo org actions` lists them for replacement: an admin revokes the device with `pasejo org revoke DEVICE`, and its owner joins again from a device that meets the policy. [Devices](devices.md#key-protection-levels) describes what each client declares and how the level takes effect.

## Policies the server enforces

Some policies concern requests no client can be trusted to refuse. Admins set them with `--server`, and the CLI passes them on without knowing them; the browser console has a field for each:

- `allowed_networks` is a list of 1 to 64 CIDR ranges. The server refuses every request concerning the organization from an address outside them, refuses a sign-in when every organization of the person excludes the address, and refuses a change of the list that would exclude the address the change comes from.
- `attestation_required`, `attestation_boot_keys` and `attestation_max_age_seconds` ask for [hardware attestations](devices.md#hardware-attestation) of device keys when devices enroll, and list devices enrolled longer ago than the maximum age [for replacement](devices.md#attestation-age-and-device-replacement).

```sh
pasejo org policy set --server 'allowed_networks=["10.0.0.0/8", "2001:db8::/32"]'
```

Behind a reverse proxy, the server takes client addresses from the forwarded headers only when the proxy's networks are listed in `trusted_proxies`; see [Limits](../self-hosting/operations.md#limits). During the [emergency sign-in window](../self-hosting/operations.md#emergency-sign-in-window), device-key sign-ins are held to `allowed_networks` as well.

## Changing policies

Only organization admins change policies. Each change is an `org.policy` entry in the membership log, so every client verifies who set a policy and when. When the organization requires [two admins](members.md#role-changes-the-log-refuses) (`pasejo org settings --two-admin true`), the change becomes a proposal that a second admin signs, with `pasejo org cosign` or with **Co-sign** in the [browser console](../clients/console/everyday-use.md#pending-actions). The command line and the browser console's [Policies tab](../clients/console/everyday-use.md#policies) set and remove policies; the Android app names the policy behind each refusal.

```sh
pasejo org policy set clipboard_allowed=false min_client_version=2026.12.7
pasejo org policy unset clipboard_allowed
```

A value that is not JSON is taken as a string, so `min_client_version=2026.12.7` needs no quotes. The CLI refuses a key it does not know and a value the key does not accept before it contacts the server. The server refuses the same, and refuses a change that would set a value looser than the one its operator requires. The [audit trail](../self-hosting/audit.md) records each change with the keys it set and unset.

## Policy layers

Up to three layers set a policy, and the strictest value of each key is in force:

- **The organization**: the policies in its membership log.
- **The server's operator**: the `[policy]` table of the server configuration, which every organization on the server is held to. See [pasejo-server](../self-hosting/server.md#configuration).
- **The device**: a TOML file of the same keys that device management places on one computer, `/etc/pasejo/policy.toml` on Linux or the file named by `PASEJO_POLICY_FILE`. It also accepts `offline_reads` and `device_approval`. On a phone, the Android app takes its device layer from the [managed configuration](../clients/android/_index.md#policy-keys) that a device policy controller sets.

```toml
# /etc/pasejo/policy.toml
clipboard_allowed = false
unlock_max_seconds = 300
device_approval = "compared"
```

The device layer never loosens the organization's policy. Keys it does not know and values of the wrong type are ignored, and a file that is not valid TOML stops every command on a remote store until it is fixed.

## Reviewing policies

`pasejo org policy show` prints the value of every key in force with its source: the log entry that set it, this computer, the server's operator, or the default. `pasejo org policy history` lists every change with its signers and whether it tightened or loosened each key. The [browser console](../clients/console/everyday-use.md#policies) shows the same table and changes, and gives admins the organization's own values to edit.

A refusal names the policy that forbids the action and who set it. The browser extension names the policy behind a refused request.

## Clients that do not know a policy

A client that does not know a policy key the organization sets, or cannot read its value, refuses every action that releases a value until it is upgraded or the key is removed. A new restriction therefore never goes unenforced on an old client. Server policies the client does not know are only shown.
