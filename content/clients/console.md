---
title: "Browser console"
description: "Administer an organization from a browser: members, devices, stores, pending actions, access reviews and the audit log."
weight: 4
aliases:
  - /organizations/console/
---

The browser console lets members of an organization approve devices, run the changes the server asks for, decide access reviews and read the verified audit log without installing the CLI. pasejo-server serves it at `<public_url>/console/`, and the server's root URL redirects there. The console never shows a secret value: a browser receives the keys for store and secret names, never the keys that decrypt values.

## Browser keys

On first use the browser generates a hybrid signing key, Ed25519 and ML-DSA-65, and an X25519 key, and keeps them in IndexedDB. The Ed25519 and X25519 keys are non-extractable WebCrypto keys, which script on the page can use but cannot read out. WebCrypto offers no ML-DSA, so the ML-DSA-65 key is a seed kept sealed by a non-extractable AES-GCM key and opened only while one signature is made. A browser device created with an Ed25519 key alone gains the ML-DSA-65 key the next time the console loads and records it in the membership log of every organization it opens, as long as the organization does not [require hybrid signatures](../organizations/hybrid-signatures.md) yet. Each browser is a device of its own in the organization's membership log, labelled after the browser, for example "Firefox console". A browser that blocks IndexedDB for the server cannot keep its keys, and the console refuses to start until site data is allowed.

Browser devices get [names only](../self-hosting/audit.md#names-only-devices). Every store's names key is wrapped to the browser devices of users who hold a grant on that store, and to every device of organization admins and auditors; the data keys that decrypt secret values go only to CLI and app devices and to the recovery recipient. A changed secret, a rotation of store keys or anything else that needs those keys has to run on a device with full keys.

Every request the console sends is signed with the browser's key, like the requests of the CLI. The console verifies the membership log, the store indexes and the audit trail itself and shows nothing it could not verify: a failed check replaces the screen with "Verification failed, so nothing is shown".

## Sign-in and approval

**Sign in** sends you to the server's [passkey page](../organizations/accounts.md#sign-in) when the server has passkeys enabled, and to your organization's identity provider otherwise. Afterwards the console lists the organizations you belong to; **Open** enrolls the browser as a device of that organization.

The first time a browser opens an organization, it shows the organization's fingerprint. Compare it with the one an admin gives you, for example the fingerprint `pasejo org create` printed when the organization was created, and continue with **The fingerprints match** only when both are equal. The browser pins the organization's first log entry from then on and refuses a log that does not start with it. In an organization that requires hybrid signatures, the fingerprint is that of the entry from which it does; see [Organization fingerprint after the switch](../organizations/hybrid-signatures.md#organization-fingerprint-after-the-switch). On its first visit the browser also pins the server's checkpoint key, both its Ed25519 and its ML-DSA-65 half, and later refuses a server presenting a different one.

A new browser then waits for approval like any other device. The waiting screen shows the browser's device fingerprint and the command to approve it from the CLI:

```sh
pasejo org approve <device> --fingerprint "<fingerprint>"
```

Another device of yours or an approver runs it after [comparing the fingerprint](../organizations/devices.md#fingerprints-and-approval); **Check again** reloads the organization once that happened. In an organization with `device_approval` set to `automatic`, the console shows a warning on every visit: a device with full keys running `pasejo org actions --run` then adds every device a member enrolls without anybody comparing a fingerprint.

## Language

The console shows its text in the first language of the browser's preferred languages (`navigator.languages`) that it supports: English, German, Spanish, French, Italian, Japanese, Korean or Chinese, the same eight languages as the CLI. Only the language part of a preference counts, so `de-AT` selects German. Without a supported preference, and for any text a translation lacks, it uses English. Dates follow the chosen language. The server's passkey pages choose their language the same way.

## Tabs

An open organization shows its name, a warning when it approves devices automatically or allows offline reads, and these tabs:

| Tab | Shows |
|---|---|
| Members | Every member with name, email, organization role and number of devices |
| Teams | Every team and its members |
| Devices | Every device with label, user, kind (`age` for CLI and app devices, "Browser" for consoles), state (active or revoked) and device fingerprint |
| Stores | One card per store with its key epoch, the number of secrets and one-time passwords, and its grants, including team grants and their expiry dates |
| Policies | The organization's [policies](../organizations/policies.md) in force, who set each one, and the history of policy changes |
| Pending actions | Changes the server found necessary, and changes waiting for a second admin's signature |
| Access reviews | Open and completed access reviews, with a decision per grant |
| Audit log | The organization's audit events after the console verified them |

The member and device lists come from the verified membership log. Store names appear only for stores whose names key reached this browser; other stores show their identifier and the note "This browser holds no key for this store's names". With `unlock_max_seconds` set, the console drops the store names once they have been shown for that long; **Show store names** unwraps them again with the browser's key.

### Stores and rotation lists

Each store card has a **Rotation list**: pick a user and **Show** lists the secrets that user could read before their access ended, whether each one changed since, and whether the user read it. Use it after removing somebody to decide which credentials to rotate. The server answers it for store admins of that store and for organization admins and auditors.

### Pending actions

The server computes the changes a membership or grant implies and lists each one to the members who can resolve it, following their [roles](../organizations/members.md#roles): admins see every action, approvers see device approvals, store admins see the rotations and revocations of their stores, and auditors see checkpoints to co-sign. The console signs what it can with the browser's key:

- **Approve** a device after typing the fingerprint shown on that device. The console computes the fingerprint from the device's record and refuses to sign when the typed one differs.
- **Run** adding a member who signed in or was provisioned, removing a deprovisioned member, synchronizing a team, revoking an expired grant or a grant an access review revoked, and co-signing an audit checkpoint.
- Rotating a store's keys and giving new devices a store's keys need the store's data keys. The console marks those actions "Needs the store's keys" and leaves them to `pasejo org actions --run` on a device with full keys.

When the organization requires attested device keys through the [`attestation_required`](../organizations/devices.md#hardware-attestation) policy, the console verifies the attestation in a device's record before it signs the approval, and refuses a device whose attestation is missing, does not verify, names other keys, keeps its keys outside secure hardware or reports an operating system the organization does not accept.

When a change needs a second admin, running it creates a proposal. Proposals appear under "Changes awaiting a second admin", where another admin signs them with **Co-sign**.

### Policies

The **Policies** tab lists every policy key with its value and source: the default, a log entry with its sequence number, author and date, or the server's operator. Server-wide settings the server enforces alone are listed as such. When the log holds a policy the console does not know, a warning says that pasejo clients release no values until they are updated or the policy is removed.

### Access reviews

The console lists the reviews you may see: admins and auditors see all of them, store admins the reviews of their stores, and reviewers the reviews they were named in. A reviewer of an open review decides each grant with **Keep** or **Revoke**; a revoke decision becomes a pending action that removes the grant. Reviews are opened with `pasejo org review`.

### Audit log

**Load and verify** fetches the organization's audit events and checkpoints, checks the hash chain, the checkpoints against the pinned checkpoint key and the auditors' co-signatures as [`pasejo audit verify`](../self-hosting/audit.md#verification) does, and reports how many of each it verified before listing the events. While offline reads are or were allowed, the tab names those periods, because reads from offline copies appear in the log only as far as devices reported them. Only admins and auditors can read the audit log; other members see "Only admins and auditors read the audit log".

## Refusals and errors

When the server or the console's own checks refuse something, the console shows the reason in place of the screen or section that needed it:

| Message | Cause |
|---|---|
| "Verification failed, so nothing is shown: …" | The membership log, a store index or the audit trail did not verify. |
| "This organization uses a newer pasejo than this copy of the console. Reload the page to load the current console." | The membership log holds an entry of a kind this copy of the console does not know, which a newer pasejo wrote. |
| "The organization's policy {policy} forbids this." | The server refused the request under one of the organization's [policies](../organizations/policies.md#policies-the-server-enforces), for example `allowed_networks` for a request from an address outside the allowed networks; `{policy}` is the policy key. |
| "The organization's plan allows no more of this. An admin can change the plan." | The organization's [plan](../self-hosting/plans.md) limit is reached. |
| "The organization's subscription lapsed. It is read-only until it is paid again." | The organization's subscription lapsed. |
| "The organization's subscription lapsed, and today's updates of existing entries are used up. More are possible tomorrow, or as soon as it is paid again." | A lapsed organization used up the updates of existing entries the server allows per day. |
| "The organization is disabled because its subscription lapsed. Only its data export remains." | The organization is disabled after its subscription lapsed. |
| "You may not see this." | Any other refusal of access by the server. |
| "Only admins and auditors read the audit log." | A member without the admin or auditor role opened the audit log. |

Anything else appears as "Something went wrong: …" with the error's message.

## Break-glass access

The link **Break-glass access** on the sign-in screen opens `<public_url>/console/break-glass.html`, where server operators sign in with the break-glass account while single sign-on is unavailable. That page lists users and organizations, suspends and reactivates users, ends their sessions, opens and closes the emergency sign-in window for up to 24 hours and verifies the server-wide audit log. The account cannot read secrets, names or membership logs. [Operations](../self-hosting/operations.md#break-glass-account) describes the account, its sign-in and the [emergency sign-in window](../self-hosting/operations.md#emergency-sign-in-window), and [pasejo-server](../self-hosting/server.md) the configuration that turns it on.
