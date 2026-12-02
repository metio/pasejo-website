---
title: "SOC 2"
description: "The SOC 2 Trust Services Criteria whose technical side pasejo supports, and what the service organisation implements itself."
weight: 3
---

A SOC 2 report is a CPA firm's attestation on a service organisation's system and controls. pasejo has no SOC 2 report, and an organisation that runs pasejo inside the system its own report describes remains responsible for designing, operating and evidencing the controls. The criteria below come from the 2017 Trust Services Criteria; the descriptions are summaries, not the AICPA's text.

| Criterion | What pasejo provides | What your organisation does |
|---|---|---|
| CC6.1 Logical access security | Client-side encryption of values and names, store keys delivered only to approved devices, and requests signed with device keys; see [Cryptography](cryptography.md) and [Request proofs](../self-hosting/audit.md#request-proofs). | Protect the server, its database, its master key and the network around it. |
| CC6.2 Registration and authorization of users | Sign-in through your identity provider, [SCIM provisioning](../organizations/members.md#scim-provisioning), and [device approval](../organizations/devices.md#fingerprints-and-approval) before a device receives any key. | Authorise each person before granting access, and run the join and removal actions. |
| CC6.3 Role-based access and least privilege | Organization [roles](../organizations/members.md#roles), per-store grants, expiring grants, [access reviews](../organizations/console.md#access-reviews), and two-admin approval of role and setting changes. Auditors see store and secret names without values. | Define roles, review access on schedule, and act on the reviews. |
| CC7.2 Monitoring of system components | The [audit trail](../self-hosting/audit.md) with export to your log management through stdout or a signed [webhook](../self-hosting/audit.md#webhook) that flags break-glass sign-ins, and [Prometheus metrics](../self-hosting/operations.md#metrics) counting refusals. | Collect the events, define alerts and investigate them. |
| A1.2 Backup and recovery | A recovery recipient and `pasejo org recover`; [several replicas](../self-hosting/operations.md#several-replicas) on one PostgreSQL database. | Back up the database and master key, and test recovery. |

The Availability criterion applies only when your report includes it.
