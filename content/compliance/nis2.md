---
title: "NIS2"
description: "The cybersecurity risk-management measures of Article 21 of the NIS2 Directive that pasejo supports, and what the entity implements itself."
weight: 6
---

Directive (EU) 2022/2555 (NIS2) obliges essential and important entities to take cybersecurity risk-management measures, and each member state sets the details in its own law. pasejo can support the measures of Article 21(2) below. Whether your organisation is in scope, which national law applies and what it requires beyond the directive are questions for your legal counsel.

| Article 21(2) | What pasejo provides | What your organisation does |
|---|---|---|
| (c) business continuity, such as backup management and disaster recovery | A recovery recipient that opens every store, `pasejo org recover`, a [break-glass account](../self-hosting/operations.md#break-glass-account) and an [emergency sign-in window](../self-hosting/operations.md#emergency-sign-in-window) for outages of the identity provider, and [several replicas](../self-hosting/operations.md#several-replicas) on PostgreSQL. | Back up the database and master key, keep the recovery identity offline, and rehearse recovery. |
| (h) policies and procedures regarding the use of cryptography and encryption | Client-side encryption of values and names, and per-store key epochs; see [Cryptography](cryptography.md). | Write the cryptography policy and assess pasejo's algorithms against it. |
| (i) access control policies | Roles, per-store grants, expiring grants, [access reviews](../organizations/console.md#access-reviews), [SCIM provisioning](../organizations/members.md#scim-provisioning), and the [audit trail](../self-hosting/audit.md). | Define the policies and run reviews and pending actions. |
| (j) multi-factor authentication | Sign-in through your identity provider, plus a device key that signs every request. | Enforce multi-factor authentication at the identity provider. |

Commission Implementing Regulation (EU) 2024/2690 sets more detailed requirements on the same topics for certain providers, among them cloud computing, data centre and managed service providers. Check its annex directly if your organisation is one of them.
