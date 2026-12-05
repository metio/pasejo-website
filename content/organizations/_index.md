---
title: "Organizations"
description: "Administer an organization on pasejo-server: members, roles, devices and policies."
weight: 50
---

An organization on a [pasejo server](../self-hosting/server.md) shares remote stores among its members. Admins grant stores to people and teams, approve the devices that receive store keys and set the policies every client enforces. The [command line](../clients/cli/_index.md) does all of this with `pasejo org`. The [browser console](../clients/console/_index.md) creates organizations, shows the organization's members, devices, stores, policies, pending actions, access reviews and audit log, approves devices, runs pending actions, co-signs changes waiting for a second admin and decides access reviews. Changing roles, grants, teams, settings and policies, managing invitations, SCIM tokens and the webhook, opening access reviews and revoking devices take the command line. The [Android app](../clients/android/_index.md) joins an organization as a device and administers nothing.

- [Members and roles](members.md): what admins, approvers, auditors and members may do, and how people join through auto-join, invitations or SCIM provisioning.
- [Devices](devices.md): device keys, fingerprints, key protection levels and hardware attestation.
- [Policies](policies.md): what devices may do with the secrets of remote stores, and where the organization may be reached from.
- [Accounts and passkeys](accounts.md): signing up and signing in with a passkey, recovery codes and the account page.
- [Paper devices](paper-devices.md): printed devices that let an admin approve a new device of their own after losing every other one.
- [Composite signatures](composite-signatures.md): the ML-DSA-87 and ECDSA P-384 signatures of devices and the server, their sizes, and where each client keeps its signing key.
- [Post-quantum keys](post-quantum.md): require post-quantum wrappings of store keys, change device keys and purge classic wrappings.
