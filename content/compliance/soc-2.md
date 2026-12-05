---
title: "SOC 2"
description: "The SOC 2 Trust Services Criteria whose technical side pasejo supports, and what the service organisation implements itself."
weight: 3
---

A SOC 2 report is a CPA firm's attestation on a service organisation's system and controls. pasejo has no SOC 2 report, and an organisation that runs pasejo inside the system its own report describes remains responsible for designing, operating and evidencing the controls. The criteria below come from the 2017 Trust Services Criteria; the descriptions are summaries, not the AICPA's text.

## CC6.1 Logical access security

**What pasejo provides:** Client-side encryption of values and names, store keys delivered only to approved devices, and requests signed with device keys; see [Cryptography](cryptography.md) and [Request proofs](../self-hosting/audit.md#request-proofs).

**What your organisation does:** Protect the server, its database, its master key and the network around it.

## CC6.2 Registration and authorization of users

**What pasejo provides:** Sign-in through your identity provider, [SCIM provisioning](../organizations/members.md#scim-provisioning), and [device approval](../organizations/devices.md#fingerprints-and-approval) before a device receives any key.

**What your organisation does:** Authorise each person before granting access, and run the join and removal actions.

## CC6.3 Role-based access and least privilege

**What pasejo provides:** Organization [roles](../organizations/members.md#roles), per-store grants, expiring grants, [access reviews](../clients/console/everyday-use.md#access-reviews), and two-admin approval of role and setting changes. Auditors see store and secret names without values.

**What your organisation does:** Define roles, review access on schedule, and act on the reviews.

## CC7.2 Monitoring of system components

**What pasejo provides:** The [audit trail](../self-hosting/audit.md) with export to your log management through stdout or a signed [webhook](../self-hosting/audit.md#webhook) that flags break-glass sign-ins, and [Prometheus metrics](../self-hosting/operations.md#metrics) counting refusals.

**What your organisation does:** Collect the events, define alerts and investigate them.

## A1.2 Backup and recovery

**What pasejo provides:** A recovery recipient and `pasejo org recover`; [several replicas](../self-hosting/operations.md#several-replicas) on one PostgreSQL database.

**What your organisation does:** Back up the database and master key, and test recovery.

The Availability criterion applies only when your report includes it.
