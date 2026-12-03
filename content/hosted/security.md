---
title: "Security"
description: "What the operator of the hosted service can and cannot see, what a compromised operator could do, and where the hosted service keeps an organization's data."
weight: 4
---

The hosted service holds no key that decrypts a secret, a secret name or a store name, the same as a server you run yourself. Every client encrypts on its own device with keys wrapped to the devices your organization approved, and the service stores and forwards ciphertext. What changes is who runs sign-in: a self-hosted organization trusts its own identity provider, while a hosted organization trusts the operator, who runs the passkey verification. Manual device approval with fingerprint comparison keeps that trust from reaching your secrets.

## What the operator sees

Like any pasejo server, the hosted service learns the structure of an organization and its access patterns, and none of the content:

| Data | Seen by the operator |
|---|---|
| Members, teams and their names, devices and their public keys, roles and grants | yes |
| Display names of accounts | yes |
| Passkey credential identifiers and public keys, sign counts, backup flags | yes |
| Sign-in times, client addresses, user agents | yes |
| Plan, seat count, storage use | yes |
| Number of secrets and one-time passwords per store | yes |
| Size of each secret | padded to at least 1 KiB, so typical secrets look alike |
| Which device fetched or wrote which secret identifier, and when | yes, without the secret's name |
| Store names, secret names, field names, URLs, values, one-time password seeds | no |
| Payment details | no, they stay with Paddle, linked to the organization's identifier |

Access patterns are the main leak: without learning a name, the operator could correlate reading one identifier with events outside pasejo, such as a deployment that follows it every time. A self-hosted server sees the same, but the operator is then you.

The service runs on Cloudflare Workers, which receive request bodies in the clear after TLS, so Cloudflare sees what the operator sees: tokens, request proofs, ciphertext and metadata. A token is useless without the device key that signs each request.

## What a compromised operator could do

An operator, or someone who took over the service, controls sign-in completely and can create a session for any account. A session alone reads nothing. To receive store keys, the attacker needs a device in your organization's membership log, and adding one takes a signature from an admin, an approver or another device of the same person:

- With `device_approval` set to `manual`, an approver compares the new device's fingerprint before signing, which stops a device the operator enrolled as it stops one a compromised identity provider enrolled. Keep this setting on the hosted service.
- With `device_approval` set to `automatic`, an admin's device running `pasejo org actions --run` approves every device a member enrolls without anybody comparing a fingerprint. The operator could then enroll a device of its own and receive store keys. pasejo warns when the setting turns automatic, and the console shows a warning while it is on.

The other attacks of a server on its clients fail as they do against a self-hosted server:

- A forged membership log entry fails signature replay on every client.
- Store keys the operator chose fail the commitments in the log.
- A rolled-back store index fails the index version every client pins.
- Showing different members different states surfaces at their next interaction.
- Rewritten audit events contradict the checkpoints that devices co-signed. See [Checkpoints](../self-hosting/audit.md#checkpoints).

An operator can still refuse service, withhold data or delete an organization; encryption does not protect against that. Exports stay open in every subscription state, so keep a recent [export](export.md) or a [recovery recipient](account.md#recovering-keys) if losing access to the service would hurt.

## Where the data lives

Each organization's data, its membership log, stores, objects, key wrappings and audit chain, is designed to live in one Durable Object restricted to Cloudflare's `eu` jurisdiction. Whether every part of the service follows it there, and whether customers outside the EU get a choice, is not decided yet. The service is designed to move onto metio.cloud later, where it keeps the same address and the same passkeys.

The service keeps point-in-time recovery for 30 days and nightly snapshots for 30 days. Both hold what the service holds: ciphertext and metadata. Restoring an organization to an earlier state makes every client refuse its index as a rollback, so a restore is an incident the organization hears about.

## Compliance

The hosted service holds no certification, attestation or audit report. The [compliance](../compliance/_index.md) pages map pasejo's features to the controls of several frameworks and list what an organization does itself; on the hosted service, metio runs the server and its backups, and your organization keeps the remaining duties, such as approving devices, reviewing access, running pending actions and keeping the audit trail.
