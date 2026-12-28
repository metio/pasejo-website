---
title: "Members and roles"
description: "What admins, approvers, auditors and members may do, and how people join an organization through auto-join, invitations or SCIM provisioning."
weight: 1
---

Every person in an organization holds exactly one role: `admin`, `approver`, `auditor` or `member`. The role decides which entries of the membership log they may sign and which requests the server answers for them. Clients and the server replay the log with the same rules, so a server that accepted an entry the rules forbid would produce a log every client refuses.

An admin assigns roles with `pasejo org role EMAIL ROLE` and removes a person with `pasejo org role EMAIL none`; see [pasejo org](../commands/pasejo-cmd-org.md). `pasejo org members` lists every member with their role and teams, one line each, admins first. Only the command line changes roles. The [browser console](../clients/console/everyday-use.md#pending-actions) runs the role changes the server lists as pending actions: adding a person who asked to join or was provisioned, and removing a person the identity provider deprovisioned.

## Teams

`pasejo org team create NAME`, `pasejo org team add TEAM EMAIL` and `pasejo org team remove TEAM EMAIL` manage teams, and a store grant to a team applies to all its members. `pasejo org team list` prints one line per team with its members, or says the organization has no teams. `pasejo org team delete NAME` deletes a team together with every store grant it holds; only admins delete teams.

## Roles

Access to secret values comes from store grants (`reader`, `writer` or `admin` on one store, given to a person or a team with `pasejo store grant`). The organization role adds the rights below on top of any grants. Only the command line gives and changes grants. The browser console lists each store's grants on its [Stores tab](../clients/console/everyday-use.md#tabs) and, as pending actions, revokes grants that expired or that an access review revoked.

| Right | admin | approver | auditor | member |
|---|---|---|---|---|
| Change roles, settings, teams and the recovery recipient | yes | no | no | no |
| Approve devices of any member | yes | yes | no | own devices only |
| Revoke devices of other members | yes | no | no | no |
| See every pending device enrollment | yes | yes | no | own only |
| Read the organization's [audit log](../self-hosting/audit.md#verification) | yes | no | yes | no |
| See every store and the secret names in it, without values | yes | no | yes | no |
| See every access review | yes | no | yes | reviews naming them as a reviewer, or of stores they administer |
| List and co-sign changes waiting for a second admin | yes | no | no | no |
| Manage SCIM tokens and run join, removal and team synchronization actions | yes | no | no | no |
| Export every store with the recovery identity (`org recover`) | yes | no | no | no |
| Create stores | yes | yes | yes | yes |

Every member may create a store and becomes its first store admin. A store admin manages that store's grants, rotates its keys and deletes it with `pasejo store delete-remote`, which removes the store on the server for every device and asks for confirmation, or takes `--force` when no terminal is attached. Under `--two-admin true` the deletion waits for a second admin and the local registration stays until it is recorded. An organization admin manages the grants of a store only when no member holds an admin grant on it any more, which rescues a store whose last store admin left.

An approver adds devices to the log. A member may approve a new device of their own from a device that is already active, which the log accepts because the author and the device's owner are the same person.

Admin and auditor devices receive [names-only keys](../self-hosting/audit.md#names-only-devices) for every store, so they see which secrets exist without being able to decrypt a value. A grant on a store gives them its full keys like anyone else.

[Pending actions](../clients/console/everyday-use.md#pending-actions) follow the roles: admins see every action, approvers see device approvals, auditors see audit checkpoints waiting for a co-signature, store admins see key rotations and grant revocations of their stores, and anyone with a grant sees key wrappings for that store.

## Role changes the log refuses

The membership log refuses a role change that would leave the organization without an admin, so the last admin cannot demote or remove themselves. With `pasejo org settings --two-admin true`, granting the admin role, changing the role of an admin, changing settings and setting the recovery recipient each need the signatures of two admins: the first admin's change is recorded as a proposal and a second admin signs it with `pasejo org cosign`, or with **Co-sign** under "Changes awaiting a second admin" on the browser console's [Pending actions](../clients/console/everyday-use.md#pending-actions) tab. The browser console changes the same settings on its [Settings tab](../clients/console/everyday-use.md#settings). Policy changes need the same two signatures; see [Changing policies](policies.md#changing-policies).

Removing a person with `none` deactivates all their devices and removes them from every team and every store grant. The stores they could read then list a key rotation under `pasejo org actions`, which a store admin runs so that names added later stay hidden from the removed devices. A rotation needs the store's data keys, so it runs only through `pasejo org actions --run` on a command line device: the browser console marks it "Needs the store's keys", and the Android app runs no pending actions.

## Auto-join

With `pasejo org settings --auto-join true`, or **Auto-join** on the browser console's [Settings tab](../clients/console/everyday-use.md#settings), anybody who signs in to the server and joins the organization, with `pasejo org join` or from the Android app's [server set-up](../clients/android/everyday-use.md#server-set-up), is listed under `pasejo org actions` to be added as a `member`. The browser console opens only organizations its user is a member of already, so it cannot join this way. Without auto-join, an admin adds each person with `pasejo org role EMAIL member`.

Auto-join records the request when a person who is not yet a member enrolls a device. An admin's `pasejo org actions --run`, or **Run** beside the action on the browser console's Pending actions tab, then appends the role change. The device itself still needs [approval](devices.md#fingerprints-and-approval): under `--device-approval manual` an approver compares its fingerprint and runs `pasejo org approve`, or types it into the device's approval in the browser console and chooses **Approve**. Under `--device-approval automatic` the next `pasejo org actions --run`, or **Run** in the browser console, approves it once its owner is a member. Joining and approving therefore take two runs in automatic mode.

Auto-join admits everyone your identity provider lets sign in to the server. Combined with automatic device approval, `org actions --run` adds new members and their devices without anyone comparing a fingerprint, and those devices become entitled to the keys of every store their owner is granted.

## Invitations

An invitation lets one person ask to join the organization without auto-join. An admin creates it:

```sh
pasejo org invitation create --org example
```

The command prints the invitation's identifier, its expiry and how to use it, then the token on standard output, shown only this once; the server keeps only the token's hash and sends no mail, so you pass the token on yourself. An invitation is redeemable once, within seven days. `pasejo org invitation list` lists the invitations with their creation and expiry times and whether each is open, used, revoked or expired, and `pasejo org invitation revoke INVITATION` revokes an open one. Only admins manage invitations, and only the command line creates, lists and revokes them. The server refuses new ones while the organization's [plan](../self-hosting/plans.md) has no free seat.

The invited person redeems the token in one of two ways:

- Someone without an account on a server that takes sign-ups by invitation opens `<public_url>/auth/signup?invitation=TOKEN` and creates an account with a passkey; see [Accounts and passkeys](accounts.md#sign-up).
- Everyone invited, with an account or a new one, joins from the CLI with `pasejo org join URL ORG --fingerprint F --invitation TOKEN`, which redeems the invitation before it enrolls the device. The Android app and the browser console do not redeem invitations.

Redeeming an invitation lists the person under `pasejo org actions` to be added as a `member`, also when auto-join is off; an admin's `pasejo org actions --run`, or **Run** in the browser console, adds them. Their device still needs [approval](devices.md#fingerprints-and-approval). An invitation that was used, revoked or has expired is refused, as is one redeemed by somebody who is a member already. See [pasejo org](../commands/pasejo-cmd-org.md) for the commands.

## SCIM provisioning

The server implements SCIM 2.0 for users and groups at `<public_url>/scim/v2/<organization id>`. An admin creates a bearer token for the identity provider's SCIM client:

```sh
pasejo org scim-token create --org example
```

The token is printed once; the server keeps only its hash. `pasejo org scim-token list` lists live tokens and `pasejo org scim-token revoke TOKEN` revokes one. A token acts on its own organization only. Only the command line manages SCIM tokens.

SCIM changes reach the membership log as pending actions, because only devices sign log entries. An admin applies them with `pasejo org actions --run`, for example from a scheduled job on an admin's machine, or one at a time with **Run** on the browser console's Pending actions tab.

| SCIM change | Effect |
|---|---|
| Active user created or reactivated | Listed to join as a `member`, also without auto-join |
| User deactivated (`active: false`) or deleted | Suspended in the organization at once, then listed for removal |
| Group created | Listed to become a team with the group's `displayName` |
| Group members changed | Listed to add or remove those members of the team |
| Group deleted | Listed to remove every member from the team |

A suspended person keeps their account, but the server treats them as holding no device and no role in that organization from the moment the identity provider deactivates them: requests that need a device or a role in the organization are refused, a new enrollment is refused, and their pending enrollments disappear from the approval list. Their sessions and their memberships in other organizations stay as they are. The membership log removes them only once an admin runs the removal action, which also deactivates their devices and starts the key rotations of their stores.

Team members are limited to people who are members of the organization, so a group member who has not joined yet is added to the team after they join.

### Identity provider setup

Configure the identity provider's SCIM client with:

| Setting | Value |
|---|---|
| Base URL | `https://pasejo.example.com/scim/v2/<organization id>`, the identifier `pasejo org create` printed |
| Authentication | HTTP header `Authorization: Bearer <token>` with the token from `org scim-token create` |
| User attributes | `userName` (required), `emails` (the primary address, otherwise the first), `displayName` or `name`, `active`, `externalId` |
| Group attributes | `displayName` (required), `members`, `externalId` |

The server supports `PATCH` and `eq` filters such as `userName eq "alice@example.com"`, with at most 200 results per page. It does not support bulk operations, sorting or ETags, and refuses every filter operator other than `eq`.

The server connects a provisioned user to the person who signs in by email address. When the SCIM user's email belongs to someone who already signed in, the SCIM record refers to that account. Otherwise the server creates an unlinked account, and the first sign-in through OpenID Connect whose verified `email` matches takes it over. An ID token with `email_verified: false` carries no email for this purpose, so make sure the provider sends verified addresses, and provision users with the same address the provider puts in the ID token. When `emails` is missing and `userName` contains an `@`, the server uses `userName` as the email address.

Group members are SCIM user identifiers the server returned for this organization; a group naming any other identifier is refused.

## Organization creation

The `[orgs]` table of the server configuration decides who may create organizations, with `pasejo org create` or on the start screen of the [browser console](../clients/console/_index.md#founding-an-organization):

```toml
[orgs]
creation = "listed"
creators = ["alice@example.com", "bob@example.com"]
```

| `creation` | Who may create organizations |
|---|---|
| `anyone` (default) | Every person who signs in to the server |
| `nobody` | No one |
| `listed` | People whose email address appears in `creators`, compared without regard to case |

A person whose identity provider sends no verified email address can never match `creators`, and neither can a [passkey account](accounts.md), which has no email address. The server's operator lets such an account, or any other, create organizations whatever `creation` says with a [founding grant](../self-hosting/server.md#founding-grants) for its account identifier. The Android app does not create organizations. The server refuses other creations and records each refusal as a denied `org.create` event in its [audit trail](../self-hosting/audit.md). The rest of the server configuration is described in [pasejo-server](../self-hosting/server.md).
