---
title: "DORA"
description: "The ICT security requirements of the Digital Operational Resilience Act that pasejo supports, and what the financial entity implements itself."
weight: 7
---

Regulation (EU) 2022/2554 (DORA) sets ICT risk-management requirements for financial entities, detailed further in regulatory technical standards such as Commission Delegated Regulation (EU) 2024/1774. pasejo can support the protection and prevention requirements of Article 9(4) below. Whether your entity is in scope and how a requirement applies to it are questions for your compliance function and legal counsel.

| Article 9(4) | What pasejo provides | What your organisation does |
|---|---|---|
| (c) policies that limit logical access to what legitimate and approved functions require | Per-store grants to people and teams, expiring grants, [access reviews](../organizations/console.md#access-reviews), [names-only keys](../self-hosting/audit.md#names-only-devices) for auditors, and key rotation after access ends. | Write the access policy, review access on the schedule your policy sets, and run the pending actions. |
| (d) strong authentication mechanisms and protection of cryptographic keys | Sign-in through your identity provider, request proofs signed by device keys, identities on hardware keys through age plugins, and store keys that only approved devices and the recovery recipient can open; see [Cryptography](cryptography.md). | Enforce strong authentication at the identity provider, decide where identities must live, and protect the recovery identity. |

For the logging requirements of the technical standards, the hash-chained [audit trail](../self-hosting/audit.md) records access and identity events, signed checkpoints make changes to it detectable, and the export copies events to your log management. Check the standards' logging articles against it; retaining and analysing the events remains your task.
