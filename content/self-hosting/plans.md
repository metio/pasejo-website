---
title: "Plans and billing"
description: "Hold organizations on pasejo-server to seat, device, store and storage limits, set their plans by hand or from Paddle subscriptions, and keep an organization on a plan nobody pays for."
weight: 6
---

Without a `[plans]` table every organization on a server is unlimited. With one, the server holds each organization that has a plan record to the limits of its plan and to the status of its subscription. An operator sets plan records with `pasejo-server plan set`, or the server derives them from Paddle Billing notifications once `[billing.paddle]` is configured. An organization without a plan record stays unlimited, so adding `[plans]` to a running server changes nothing for existing organizations until they get a record.

> [!NOTE]
> Release 2026.12.4 carries the `[plans]` table with `default`, `orgs_per_account`, `delete_lapsed` and `catalog`, and the commands `plan set` and `plan list`. The `lapsed_replacements_per_day` key, the `[billing]` table and `plan attach` are on pasejo's main branch and arrive with the first release after 2026.12.4. The server refuses to start with a key or table it does not know.

## Plan catalog

Each plan in `[plans.catalog.<name>]` names up to four limits. A limit left out is unlimited:

| Key | Counts |
|---|---|
| `seats` | Members with a role, machine users excluded |
| `devices_per_person` | Active devices of one user |
| `stores` | Stores that are not deleted |
| `storage_bytes` | Bytes of stored objects, every kept version included |

```toml
[plans]
default = "team"
orgs_per_account = 3

[plans.catalog.team]
seats = 10
devices_per_person = 5
stores = 50
storage_bytes = 1073741824

[plans.catalog.complimentary]
```

The other keys of `[plans]`:

| Key | Default | Purpose |
|---|---|---|
| `default` | none | The plan every new organization gets. Without it a new organization gets no plan record and is unlimited. It must name a plan of the catalog, or the server refuses to start. |
| `orgs_per_account` | unlimited | How many organizations one account may found |
| `delete_lapsed` | `false` | Delete the data of organizations whose subscription lapsed 30 days ago. Deletion cannot be undone; each one is recorded as `org.delete` in the server's audit chain. |
| `lapsed_replacements_per_day` | `100` | How many commits a lapsed organization may make per UTC day that replace one existing entry; `0` allows none |

A plan record naming a plan the catalog lacks allows nothing to grow, so a typo in a plan name fails closed. A request past a limit is refused with `plan_limit`, which pasejo clients show in the user's language.

## Subscription status

A plan record carries a status of `active`, `past-due` or `lapsed`. An active or past-due organization works without restriction. A lapsed organization goes through two phases, counted from the moment its record entered `lapsed`:

- For 7 days it is read-only. Members still read their secrets and protect the organization: they revoke devices, remove members and grants, and rotate store keys. A commit that replaces exactly one existing entry also passes, up to `lapsed_replacements_per_day` per day, so HOTP codes keep advancing. Adding, removing or renaming entries is refused with `plan_lapsed`, and a spent daily allowance with `plan_lapsed_limit`.
- After those 7 days the organization is disabled: every request is refused with `plan_disabled`, except reading the membership log and the organization's recovery data, which [`pasejo org recover`](../commands/pasejo-cmd-org.md) needs to decrypt every store with the organization's recovery identity.

From 30 days after lapsing, the organization's data may be deleted, which happens only when `delete_lapsed` is on. Setting the status back to `active` ends the lapse.

## Setting plans by hand

The plan commands run against the server's configuration and database, in the same image as the server:

```sh
podman exec pasejo-server pasejo-server plan set <org> --plan team --status active
podman exec pasejo-server pasejo-server plan list
```

`plan set` takes the organization's identifier and either option or both. `--plan` must name a plan of the catalog, and an organization without a record needs one. `--status` takes `active`, `past-due` or `lapsed`; left out, the status stays as it is. Every change is recorded as `plan.set` in the organization's audit log.

`plan set` and `plan list` print one tab-separated line per organization: its identifier, plan, status and current phase, the seats a subscription bought if any, and for a lapsed organization the times from which it is disabled and deletable.

## Plans nobody pays for

A plan that no `[billing.paddle.prices]` entry sells, such as `complimentary` in the catalog above, reaches an organization only through `plan set`. Such an organization stays active and within its plan's limits for as long as the record stands. Payment notifications change only the plan record of an organization whose subscription an operator attached, so a subscription its founder buys later leaves the hand-set plan alone, through every state up to its cancellation. Attaching a subscription to the organization replaces the hand-set plan with the subscription's, and from then on the subscription decides.

## Paddle Billing

With `[billing.paddle]` the server serves `POST <public_url>/v1/billing/paddle` for Paddle's notifications and keeps each subscription's newest state:

```toml
[billing.paddle]
secret_file = "/etc/pasejo-server/paddle-secret"
tolerance_seconds = 5

[billing.paddle.prices]
pri_01gsz8x8sawmvhz1pv30nge1ke = "team"
```

| Key | Purpose |
|---|---|
| `secret_file` | The file holding the notification destination's secret key (`pdl_ntfset_…`) |
| `tolerance_seconds` | How far the timestamp of a notification's signature may be from the server's clock, in either direction; 5 by default |
| `prices` | Paddle price identifiers, each with the catalog plan it sells. A price mapping to a plan the catalog lacks keeps the server from starting. |

Create a notification destination in Paddle for that URL with the subscription events, and keep its secret key in `secret_file`. The server refuses a notification without a valid `Paddle-Signature` with `401`, answers `400` for a signed body that is no Paddle notification, and acknowledges transaction events and other events it does not use without storing anything. Notifications may arrive repeated and in any order: the server keeps the state of the newest event of each subscription.

Paddle's subscription statuses map to plan statuses: `active` and `trialing` to `active`, `past_due` to `past-due`, and `paused` and `canceled` to `lapsed`. The seats a subscription buys replace the seat limit of its plan in the catalog.

A subscription pays for an organization once an operator attaches it:

```sh
podman exec pasejo-server pasejo-server plan attach <org> <subscription>
```

`<subscription>` is Paddle's identifier of the subscription (`sub_…`), and `--provider` defaults to `paddle`. A subscription pays for one organization only. Attaching sets the organization's plan, seats and status from the subscription, and every later notification about the subscription updates them. The checkout may name the buying pasejo account in its custom data as `pasejo_account`; it never names an organization.
