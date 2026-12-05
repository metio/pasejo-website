---
title: "Paper devices"
description: "Printed break-glass devices that let an organization admin approve a new device of their own after losing every other one."
weight: 4
---

A paper device is a device of an organization admin whose keys exist only on paper. An admin who loses every other device uses it to approve a new device of their own, without asking another admin and without the server's help beyond a sign-in. The keys never reach the server, the device can approve and revoke only devices of the same person, and every sign-in with it raises an alert at the [audit webhook](../self-hosting/audit.md#webhook).

## Creation

Create a paper device from one of your active devices with `pasejo org paper-device create`. Only admins hold paper devices; the command refuses anyone else, and every client refuses a log entry that adds a paper device for a member who is not an admin.

```sh
pasejo org paper-device create --output paper-key.toml
```

pasejo generates the device's keys on this computer, writes them to the file, readable by you only, and then adds the device to the organization's [membership log](members.md) as a device of yours, labelled `paper` unless `--label` names it otherwise. It refuses a file that already exists, and removes the file again when the log refuses the device. It then wraps the keys of every store you hold a grant on for the paper device and prints the device's identifier, its [fingerprint](devices.md#fingerprints-and-approval) and how many stores it wrapped. Print the file, keep the paper offline, and delete the file from the computer.

A paper device is added from a person's own sign-in, through the identity provider or a passkey. The server refuses to add one from a machine, emergency or paper session, and the keys of a paper device never sign in to enroll.

## The printed sheet

The file is TOML and holds everything the paper device needs on a computer with no other pasejo setup:

| Field | Content |
|---|---|
| `version` | the file format, `2` |
| `server` | the URL of the pasejo server |
| `org`, `org_name` | the organization's identifier and name |
| `genesis` | the hash of the organization's first log entry, so a server cannot show the paper device another log |
| `device`, `user` | the paper device's identifier and the admin it belongs to |
| `signing_key` | the [composite](composite-signatures.md) ML-DSA-87 and ECDSA P-384 signing key, as `v1:mldsa87-p384:…` |
| `identity` | a post-quantum age identity (`AGE-SECRET-KEY-PQ-1…`), to which store keys are wrapped |

The keys are in clear text: anyone who reads the sheet holds the device. Because the identity is post-quantum, a paper device keeps working in an organization that requires post-quantum wrappings. pasejo refuses a file of another format version as not a paper key file.

## Recovery after losing every device

1. On the new computer, sign in to the server as usual and run `pasejo org join`. It prints the new device's identifier and fingerprint, and the device waits for approval.
2. On any computer with pasejo, type the sheet back into a file and approve the new device with it:

   ```sh
   pasejo org paper-device approve --key paper-key.toml DEVICE --fingerprint FINGERPRINT
   ```

   pasejo signs in with the paper device, checks that the log still holds it as an active paper device with the keys in the file, and approves the device only when it is a pending enrollment of yours and its fingerprint is `FINGERPRINT`. It then wraps the keys of every store you hold a grant on for the new device and signs out.
3. Revoke each lost device with the same key file:

   ```sh
   pasejo org paper-device revoke --key paper-key.toml DEVICE
   ```

The approval and the revocations are ordinary [device changes](devices.md#fingerprints-and-approval): the server ends a revoked device's sessions and lists a rotation of the keys of every store it held under `pasejo org actions`.

When a store's keys cannot be wrapped for the new device, pasejo names the store and asks to run `pasejo org actions --run` on a device that holds its keys. That happens when the organization's [`key_protection`](devices.md#key-protection-levels) level is `verified` or `hardware`: the paper device's identity is a plain file, so it meets no level above `any`, receives no store keys and has none to pass on. Under such a level, the paper device still approves the new device, and another holder of each store's keys completes the wrapping.

Once used, revoke the paper device with `pasejo org revoke DEVICE` like any other device and create a new one, since its keys have been typed into a computer.

## Sign-in and limits

A paper device signs in by signing a challenge the server issues. The challenge is valid for five minutes and is accepted once. The server looks for an active paper device with the signing key, refuses the sign-in when the admin's account is suspended, and applies the organization's [`allowed_networks`](policies.md#policies-the-server-enforces) as it does for every sign-in. The resulting session is a `paper` session that lasts 15 minutes.

A paper session reaches only the membership log of its own organization, the pending enrollments of its own user, its own store key wrappings and the upload of wrappings for its user's devices. It holds no organization role on the server, reads no index and no object, and reaches no other organization. Its key acts only in a paper session, and a paper session acts only through its paper device.

The membership log adds rules that every client enforces when it replays the log, whatever the server lets through. A paper device signs only as the author of an entry that:

- adds a device of its own user that is not a paper device, or
- revokes a device of its own user.

It cannot co-sign an entry or make any other change. The server further requires that a device a paper session adds is one its user enrolled through a sign-in of their own, exactly as enrolled, so a key file in someone else's hands cannot bring in a device of whoever holds it.

The admin check applies when the paper device is added. Changing the person's role later leaves the paper device active; removing them from the organization deactivates all their devices, the paper device included. Revoke the paper device with `pasejo org revoke DEVICE` when an admin steps down.

## Audit

Every paper sign-in is an audit event `auth.paper`. A successful one names the organization and the paper device, and marks the [webhook batch](../self-hosting/audit.md#webhook) that carries it as an alert, as a break-glass sign-in does, since it needed neither the identity provider nor a passkey. A refused one is recorded with the outcome `denied` and the reason in its detail. The entries the paper device appends and the wrappings it uploads are audited like those of any other device.
