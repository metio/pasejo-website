---
title: "Browser console"
description: "Found and administer an organization from a browser: members, devices, stores, pending actions, access reviews and the audit log."
weight: 4
aliases:
  - /organizations/console/
---

The browser console lets members of an organization approve devices, run the changes the server asks for, decide access reviews and read the verified audit log without installing the CLI. pasejo-server serves it at `<public_url>/console/`, and the server's root URL redirects there. The console never shows a secret value: a browser receives the keys for store and secret names, never the keys that decrypt values.

The tabs of an open organization, from members and stores to pending actions,
access reviews and the audit log, are described under [Everyday use](everyday-use.md),
and the console's languages and its refusals and errors under [Reference](reference.md).

## Browser keys

On first use the browser generates a [composite signing key](../../organizations/composite-signatures.md) of ML-DSA-87 and ECDSA P-384, and an X-Wing key (ML-KEM-768 + X25519) that names-only wrappings are sealed to, and keeps them in IndexedDB. The P-384 key and the X25519 half are non-extractable WebCrypto keys, which script on the page can use but cannot read out. WebCrypto offers no ML-DSA, so the ML-DSA-87 half is a seed kept sealed by a non-extractable AES-GCM key and opened only while one signature is made. WebCrypto offers no ML-KEM either, so the ML-KEM-768 half is a seed kept sealed by a non-extractable AES-GCM key and opened only while one wrapping is opened. A browser that holds a stored device without a composite signing key replaces it with a new device, which needs approval again. Each browser is a device of its own in the organization's membership log, labelled after the browser, for example "Firefox console". A browser that blocks IndexedDB for the server cannot keep its keys, and the console refuses to start until site data is allowed.

Browser devices get [names only](../../self-hosting/audit.md#names-only-devices). Every store's names key is wrapped to the browser devices of users who hold a grant on that store, and to every device of organization admins and auditors; the data keys that decrypt secret values go only to CLI and app devices and to the recovery recipient. A changed secret, a rotation of store keys or anything else that needs those keys has to run on a device with full keys.

Every request the console sends is signed with the browser's key, like the requests of the CLI. The console verifies the membership log, the store indexes and the audit trail itself and shows nothing it could not verify: a failed check replaces the screen with "Verification failed, so nothing is shown".

## Sign-in and approval

**Sign in** sends you to the server's [passkey page](../../organizations/accounts.md#sign-in) when the server has passkeys enabled, and to your organization's identity provider otherwise. Afterwards the console lists the organizations you belong to; **Open** enrolls the browser as a device of that organization. An account that belongs to no organization sees the start screen instead, described under [Founding an organization](#founding-an-organization).

The first time a browser opens an organization, it shows the organization's fingerprint. Compare it with the one an admin gives you, for example the fingerprint `pasejo org create` printed when the organization was created, and continue with **The fingerprints match** only when both are equal. The browser pins the organization's first log entry from then on and refuses a log that does not start with it. On its first visit the browser also pins the server's checkpoint key and later refuses a server presenting a different one with "Verification failed, so nothing is shown: the server's checkpoint key differs from the pinned one".

A new browser then waits for approval like any other device. The waiting screen shows the browser's device fingerprint and the command to approve it from the CLI:

```sh
pasejo org approve <device> --fingerprint "<fingerprint>"
```

Another device of yours or an approver runs it after [comparing the fingerprint](../../organizations/devices.md#fingerprints-and-approval); **Check again** reloads the organization once that happened. In an organization with `device_approval` set to `automatic`, the console shows a warning on every visit: a device with full keys running `pasejo org actions --run` then adds every device a member enrolls without anybody comparing a fingerprint.

## Founding an organization

An account that belongs to no organization, and has no enrollment waiting in one, lands on **Create your organization** after signing in. The server's [`[orgs]`](../../organizations/members.md#organization-creation) table and the operator's [founding grants](../../self-hosting/server.md#founding-grants) decide what the screen offers:

| `[orgs]` `creation` | Start screen |
|---|---|
| `anyone` (default) | The form, for every account |
| `listed` | The form for accounts whose email address appears in `creators` or that hold a founding grant; the refusal for every other account, passkey accounts included |
| `nobody` | The form for accounts that hold a founding grant; the refusal for every other account |

The form asks for the **Name of the organization**, at most 200 bytes, and **Create organization** creates it. An empty or longer name is refused with "Give the organization a name of at most 200 bytes." The browser writes and signs the organization's first membership log entry itself, which makes the browser the organization's first device and you its admin. Because the browser made that entry, it pins it without asking you to compare the organization's fingerprint and opens the new organization at once.

The founding browser is a [names-only device](../../self-hosting/audit.md#names-only-devices) like every browser: it approves your other devices and manages members, but it never receives the keys that decrypt secret values. Creating stores and reading or writing secrets need a CLI or app device, so enroll one next:

1. Sign in to the server from the CLI with `pasejo server login <public_url>`, or set up the [Android app](../android/_index.md).
2. Join the organization with `pasejo org join <public_url> <org> --fingerprint <fingerprint>`, or in the app's setup. Both ask for the organization's identifier and fingerprint; the console's screens show neither.
3. In the console, open **Pending actions**, type the fingerprint the new device shows and choose **Approve**.

Until a second device is approved, the browser holds the organization's only device keys, in its IndexedDB. The start screen says so before you create the organization: "Enroll the CLI or the app next and approve it here: clearing this browser's site data before then removes the organization's only device."

An account that may not create organizations sees "This server does not let your account create organizations. Ask an admin of an existing organization to add you, or the server's operator to let you create one." Below it, the screen shows the account's identifier with a **Copy** button; the operator passes that identifier to `pasejo-server founding allow`. When the browser refuses the clipboard, the console says "The browser did not allow copying. Select the identifier and copy it yourself." When the server refuses the creation as forbidden although the form was shown, for example because the operator revoked a founding grant in the meantime, the console shows the same refusal message.

The start screen appears only while the account belongs to no organization. A member of an organization creates further organizations with [`pasejo org create`](../../commands/pasejo-cmd-org.md), under the same rules.

## Break-glass access

The link **Break-glass access** on the sign-in screen opens `<public_url>/console/break-glass.html`, where server operators sign in with the break-glass account while single sign-on is unavailable. That page lists users and organizations, suspends and reactivates users, ends their sessions, opens and closes the emergency sign-in window for up to 24 hours and verifies the server-wide audit log. The account cannot read secrets, names or membership logs. [Operations](../../self-hosting/operations.md#break-glass-account) describes the account, its sign-in and the [emergency sign-in window](../../self-hosting/operations.md#emergency-sign-in-window), and [pasejo-server](../../self-hosting/server.md) the configuration that turns it on.
