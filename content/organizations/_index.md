---
title: "Organizations"
description: "Administer an organization on pasejo-server: members, roles, devices and policies."
weight: 50
---

An organization on a [pasejo server](../self-hosting/server.md) shares remote stores among its members. Admins grant stores to people and teams, approve the devices that receive store keys and set the policies every client enforces. They do so with `pasejo org` on the command line, and the [browser console](../clients/console/_index.md) shows the organization's members, devices, stores, policies, pending actions, access reviews and audit log.

- [Members and roles](members.md): what admins, approvers, auditors and members may do, and how people join through auto-join, invitations or SCIM provisioning.
- [Devices](devices.md): device keys, fingerprints, key protection levels and hardware attestation.
- [Policies](policies.md): what devices may do with the secrets of remote stores, and where the organization may be reached from.
- [Accounts and passkeys](accounts.md): signing up and signing in with a passkey, recovery codes and the account page.
- [Hybrid signatures](hybrid-signatures.md): move devices to Ed25519 and ML-DSA-65 signing keys, require hybrid signatures and compare the organization's new fingerprint.
