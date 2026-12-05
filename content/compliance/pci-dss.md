---
title: "PCI DSS"
description: "The PCI DSS v4.0.1 requirements pasejo supports for credentials of the cardholder data environment, and what the entity implements itself."
weight: 8
---

PCI DSS applies to entities that store, process or transmit payment card data, and a Qualified Security Assessor or the entity itself assesses compliance. pasejo is not meant to store account data. It can hold the passwords, keys and tokens of people and systems in the cardholder data environment, and supports the requirements below for those credentials. Requirement numbers follow PCI DSS v4.0.1; the descriptions are summaries.

## 7.2.4 Review of user accounts and access privileges at least once every six months

**What pasejo provides:** [Access reviews](../clients/console/everyday-use.md#access-reviews) with due dates and a decision per grant, and grants that expire at a set day.

**What your organisation does:** Open reviews at least every six months, record management's acknowledgement, and run the revoke actions.

## 8.2.2 Shared authentication credentials only by exception

**What pasejo provides:** Shared credentials readable only by people with a grant, with each read recorded as an audit event naming the person's device.

**What your organisation does:** Justify, approve and limit each shared credential.

## 8.3.2 Authentication factors unreadable during transmission and storage

**What pasejo provides:** Values encrypted on the client before they are stored or sent; see [Cryptography](cryptography.md).

**What your organisation does:** Run the server behind TLS and assess the algorithms against your definition of strong cryptography.

## 8.6.2 No passwords of application and system accounts hard coded in scripts or configuration

**What pasejo provides:** `pasejo exec` and `pasejo secret resolve` hand values to processes at run time, [machine users](../self-hosting/machine-sign-in.md) sign in with workload identity tokens, and the [External Secrets bridge](../self-hosting/external-secrets.md) serves values to Kubernetes.

**What your organisation does:** Remove credentials from scripts and configuration and read them through pasejo.

## 8.6.3 Protection and change of application and system account passwords

**What pasejo provides:** Access limited to grants, an audit event for every read, and `store rotation` listing what a removed person read.

**What your organisation does:** Change those passwords on the schedule your risk analysis sets and when they are exposed.

## 10.2.1.2 Logging of all actions by individuals with administrative access

**What pasejo provides:** Audit events for membership log changes, grants, approvals and every break-glass action.

**What your organisation does:** Collect and review the events.

## 10.3.2 Audit logs protected from modification

**What pasejo provides:** A hash chain with signed [checkpoints](../self-hosting/audit.md#checkpoints) that `pasejo audit verify` checks, and export as events are written.

**What your organisation does:** Keep the exported copy where server administrators cannot change it.

## 10.5.1 Audit log history retained for at least twelve months

**What pasejo provides:** Events stay until pruned; `retention_days` controls pruning.

**What your organisation does:** Set `retention_days` to at least 365 or keep the exported events for twelve months, three of them immediately available.

## 8.4.2 Multi-factor authentication into the cardholder data environment

Multi-factor authentication into the cardholder data environment happens at your identity provider and the systems themselves; pasejo adds a device key to every request and does not replace it.
