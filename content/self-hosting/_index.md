---
title: "Self-hosting"
description: "Run pasejo-server and pasejo-bridge on your own infrastructure."
weight: 60
---

pasejo-server holds the remote stores of organizations, signs people in through your OpenID Connect provider and keeps the audit trail, and it never holds a key that decrypts a value or a name. pasejo-bridge serves secrets of remote stores to Kubernetes through External Secrets Operator.

- [pasejo-server](server.md): run the server from its signed image or release binaries.
- [Kubernetes with kurly](kubernetes.md): deploy pasejo-server and pasejo-bridge with the kurly workloads.
- [Machine sign-in](machine-sign-in.md): sign CI jobs, servers and pasejo-bridge in with workload tokens.
- [Audit trail](audit.md): what the server records, how clients verify it, and how to export, retain and check it.
- [Operations](operations.md): break-glass access, the emergency sign-in window, replicas, limits, metrics and logs.
- [Plans and billing](plans.md): hold organizations to plan limits, set by hand or from Paddle subscriptions.
- [Moving an organization](moving.md): export an organization from one server and import it on another.
- [Upgrading](upgrading.md): the releases that need more than a new binary, and what to run for each.

## Integrations

- [External Secrets bridge](../integrations/external-secrets.md): serve secrets of remote stores to Kubernetes through pasejo-bridge and External Secrets Operator.
