---
title: "Organizations and plans"
description: "Create an organization on the hosted service, what its plan limits, what happens when a subscription lapses, and how people join through invitations."
weight: 2
---

On the hosted service, an organization is what a subscription pays for. Creating one starts a subscription per seat, people join through invitations an admin passes on, and when the subscription ends the organization winds down in stages while its data export stays open. Inside the organization everything works as on a server you run yourself: [members and roles](../organizations/members.md), [devices](../organizations/devices.md), [policies](../organizations/policies.md) and the [console](../clients/console/_index.md).

## Creating an organization

1. [Sign up](account.md#signing-up) or sign in at app.pasejo.org.
2. Without an organization or an invitation, the console offers to start a subscription and opens Paddle's checkout.
3. When the checkout completes, the console creates the organization. You are its founder and first admin.

While the service is in [early access](early-access.md), the console offers no checkout: an account creates an organization once the operator has granted its request for early access.

The console creates the organization with the browser's own device key, so the browser is the organization's first device. A browser device receives [names only](../self-hosting/audit.md#names-only-devices) and never reads secret values, so the next step is to enroll the [command line](../clients/cli/_index.md) or the [Android app](../clients/android/_index.md) and approve it from the console. That device receives full keys and creates the first store.

> [!WARNING]
> Until a second device is enrolled, the browser's key is the organization's only device. Clearing the browser's site data then leaves nobody who could approve a replacement device. Enroll a second device right after creating the organization, and set a [recovery recipient](account.md#recovering-keys).

Each account may create only a small number of organizations. A person using pasejo alone creates an organization of one.

## Paying

Paddle sells the subscription as merchant of record, so VAT and sales tax, invoices, refunds and cancellations go through Paddle. Paddle keeps the billing contacts and payment details; the service keeps only the organization's plan record and links it to Paddle's subscription.

## Plans

> [!NOTE]
> Plan names, prices and limits are published when the private beta opens.

A plan sets these limits, and the service refuses a request that would exceed one with the error `plan_limit`, which the CLI, the Android app and the console translate:

| Limit | What counts |
|---|---|
| Seats | Members with a role other than `none`, not counting machine users. The number of seats is what you buy. |
| Devices per person | Approved devices of one member |
| Stores | Remote stores of the organization |
| Storage | The space the organization's data takes on the service |

A full plan refuses new invitations, new members, `device.add` past the device limit, new stores and commits that would exceed the storage quota. Existing data stays readable.

## When a subscription lapses

A failed payment does not lock a team out at once. While Paddle retries the payment, the organization keeps working. A subscription lapses when Paddle cancels it or its retries run out, and then the organization winds down in stages:

| State | Begins | What works |
|---|---|---|
| Active | the checkout completes or a payment succeeds | everything within the plan's limits |
| Past due | a renewal payment fails while Paddle still retries it | everything |
| Lapsed | the subscription is cancelled or the retries run out | reads, the data export, and writes that protect what the organization has |
| Disabled | seven days after the lapse | sign-in and the data export only |
| Deleted | thirty days after the lapse | nothing: the organization, its stores and its backups are removed |

A lapsed organization is read-only, except for writes that protect it: revoking a lost device, removing a member, taking away a store grant, rotating store keys and uploading the new wrappings, so that a revocation can complete. New members, devices, stores and secrets are refused, and so are commits that change a secret. HOTP codes advance a counter with a commit, so they stop working while the organization is lapsed.

A payment while the organization is lapsed or disabled makes it active again. After deletion nothing can be restored, so [export the organization](export.md) before then if you want to keep it.

## Invitations

People join a hosted organization through invitations. The service sends no mail: an admin creates an invitation and passes its link on.

```sh
pasejo org invitation create
```

The command prints the invitation's token once. The service keeps only a hash of it. Each invitation is valid for seven days and for one person. `pasejo org invitation list` shows every invitation with its state, and `pasejo org invitation revoke INVITATION` revokes an open one. Only admins manage invitations, and creating one needs a free seat.

A person without an account opens `https://app.pasejo.org/auth/signup?invitation=TOKEN` and signs up with a passkey; the sign-up redeems the invitation. Everyone invited joins with the command pasejo prints beside the token:

```sh
pasejo org join https://app.pasejo.org ORG --fingerprint FINGERPRINT --invitation TOKEN
```

Invited people pay nothing themselves; they take a seat of the organization's subscription. Redeeming an invitation only asks to join: the join appears among the organization's [pending actions](../clients/console/everyday-use.md#pending-actions), an admin gives the person a role, and their device still needs [approval](../organizations/devices.md#fingerprints-and-approval) before it receives any keys. The seat check runs again when the role is granted.
