---
title: "Everyday use"
description: "The tabs of an organization in the browser console: members, teams, devices, stores and rotation lists, settings, policies, pending actions, access reviews and the audit log."
weight: 1
---

Browser keys, sign-in and approval are described under [Browser console](_index.md).

## Tabs

An open organization shows its name, a warning when it approves devices automatically or allows offline reads, and these tabs:

| Tab | Shows |
|---|---|
| Members | Every member with name, email, organization role and number of devices |
| Teams | Every team and its members |
| Devices | Every device with label, user, kind (`age` for CLI and app devices, "Browser" for consoles), state (active or revoked) and device fingerprint |
| Stores | One card per store with its key epoch, the number of secrets and one-time passwords, and its grants, including team grants and their expiry dates |
| Settings | The organization's settings, and what each one does |
| Policies | The organization's [policies](../../organizations/policies.md) in force, who set each one, and the history of policy changes |
| Pending actions | Changes the server found necessary, and changes waiting for a second admin's signature |
| Access reviews | Open and completed access reviews, with a decision per grant |
| Audit log | The organization's audit events after the console verified them |

The member and device lists come from the verified membership log. Store names appear only for stores whose names key reached this browser; other stores show their identifier and the note "This browser holds no key for this store's names". With `unlock_max_seconds` set, the console drops the store names once they have been shown for that long; **Show store names** unwraps them again with the browser's key.

### Stores and rotation lists

Each store card has a **Rotation list**: pick a user and **Show** lists the secrets that user could read before their access ended, whether each one changed since, and whether the user read it. Use it after removing somebody to decide which credentials to rotate. The server answers it for store admins of that store and for organization admins and auditors.

### Pending actions

The server computes the changes a membership or grant implies and lists each one to the members who can resolve it, following their [roles](../../organizations/members.md#roles): admins see every action, approvers see device approvals, store admins see the rotations and revocations of their stores, and auditors see checkpoints to co-sign. The console signs what it can with the browser's key:

- **Approve** a device after typing the fingerprint shown on that device. The console computes the fingerprint from the device's record and refuses to sign when the typed one differs.
- **Run** adding a member who signed in or was provisioned, removing a deprovisioned member, synchronizing a team, revoking an expired grant or a grant an access review revoked, and co-signing an audit checkpoint.
- Rotating a store's keys and giving new devices a store's keys need the store's data keys. The console marks those actions "Needs the store's keys" and leaves them to `pasejo org actions --run` on a device with full keys.

A device the console approves therefore gets no store keys from the browser. When a store still has to give the approved device its keys, the console answers the approval with "Approved. The device gets its store keys once a device holding them runs pasejo org actions --run, or when an admin with those keys approves it with pasejo org approve." See [Store keys of an approved device](../../organizations/devices.md#store-keys-of-an-approved-device).

When the organization requires attested device keys through the [`attestation_required`](../../organizations/devices.md#hardware-attestation) policy, the console verifies the attestation in a device's record before it signs the approval, and refuses a device whose attestation is missing, does not verify, names other keys, keeps its keys outside secure hardware or reports an operating system the organization does not accept.

When a change needs a second admin, running it creates a proposal. Proposals appear under "Changes awaiting a second admin", with the old and the new value of each setting and policy they change, and another admin signs them with **Co-sign**.

### Settings

The **Settings** tab lists the settings `pasejo org settings` changes: device approval, the second admin, auto-join, offline reads and post-quantum keys. Where the server's operator holds a stricter value, the tab names it. Admins change the values with **Review changes**; everybody else reads them.

Nothing is sent before a review. It lists the old and the new value of everything that changes, says whether a second admin has to co-sign, and warns about consequences: devices approved without a comparison, values kept in offline copies, devices with classic keys or weaker key protection that receive no store keys of new epochs, and a second admin being required while the organization has only one admin. **Confirm** signs the change with the browser's key. When the membership log changed what the review showed in the meantime, the console shows the review again instead of sending the change.

### Policies

The **Policies** tab lists every policy key with its value and source: the default, a log entry with its sequence number, author and date, or the server's operator. Server-wide settings the server enforces alone are listed as such. When the log holds a policy the console does not know, a warning says that pasejo clients release no values until they are updated or the policy is removed.

Admins find the organization's own values below that table, with the operator's value beside each. **Review changes** sets every field that differs, through the same review as a setting, and **Remove** takes back one policy, including one the console does not know. The console refuses a `min_client_version` newer than the server, because every client, the console included, would then refuse to change the organization and nobody could take the policy back.

### Access reviews

The console lists the reviews you may see: admins and auditors see all of them, store admins the reviews of their stores, and reviewers the reviews they were named in. A reviewer of an open review decides each grant with **Keep** or **Revoke**; a revoke decision becomes a pending action that removes the grant. Reviews are opened with `pasejo org review`.

### Audit log

**Load and verify** fetches the organization's audit events and checkpoints, checks the hash chain, the checkpoints against the pinned checkpoint key and the auditors' co-signatures as [`pasejo audit verify`](../../self-hosting/audit.md#verification) does, and reports how many of each it verified before listing the events. While offline reads are or were allowed, the tab names those periods, because reads from offline copies appear in the log only as far as devices reported them. Only admins and auditors can read the audit log; other members see "Only admins and auditors read the audit log".
