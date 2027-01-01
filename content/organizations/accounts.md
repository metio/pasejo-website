---
title: "Accounts and passkeys"
description: "Create an account on pasejo-server with a passkey, sign in with it, keep recovery codes and manage passkeys on the account page."
weight: 4
---

A pasejo server whose operator enabled [passkeys](../self-hosting/server.md#passkeys) lets people sign in with a passkey saved on their computer, on their phone or on a security key, and, depending on its registration setting, create an account with one. A passkey account needs only a display name and a passkey; the server stores no email address for it. On a server whose [`[orgs]`](members.md#organization-creation) table lists organization creators by email address, a passkey account therefore creates organizations only with a [founding grant](../self-hosting/server.md#founding-grants) from the server's operator. The account signs a person in to the server. Reading a remote store still needs a device the organization approved; see [Devices](devices.md).

## Sign-in

With passkeys enabled, every browser sign-in starts on the server's passkey page: `pasejo server login` on the command line, the Android app and the [browser console](../clients/console/_index.md) all send you there. **Sign in with a passkey** asks the browser for a passkey of the server. On a server that also has an identity provider configured, the page offers **Sign in with your identity provider** as well, which continues the same sign-in there.

A sign-in started by `pasejo server login` ends with **Approve this device?**: the page shows your name, the device's label and its fingerprint. Choose **Approve** only when the device shows the same fingerprint, then return to it; it signs in within a few seconds. **Deny** ends the sign-in without signing the device in.

## Sign-up

**Create an account** on the passkey page, or `<public_url>/auth/signup`, asks for a display name of 1 to 64 characters and creates the account with a new passkey. The server's `registration` setting decides who may do that:

| `registration` | Who may create an account |
|---|---|
| `nobody` (default) | No one; the server signs in existing accounts only |
| `invited` | People holding an open [invitation](members.md#invitations) |
| `anyone` | Everybody who reaches the sign-up page |

When sign-up is closed, the page says "This server does not take sign-ups. Ask its operator for an account." An invitation link has the form `<public_url>/auth/signup?invitation=<token>`. Signing up through it redeems the invitation, which asks the organization's admins to add you as a member. An invitation that was used, revoked or has expired is refused with "This invitation was used, revoked or has expired. Ask for a new one.", and the sign-up is also refused while the organization's [plan](../self-hosting/plans.md) admits no further member.

## Recovery codes

A new account receives ten recovery codes, shown once right after the sign-up. Write them down or keep them in a safe place. Each code signs you in once if you lose your passkeys, and the server keeps only their hashes. The codes give back sign-in only: reading stores still needs a device your organization approved.

The same screen offers **Add a passkey** for a second passkey, such as a security key or a passkey with another provider, so that losing one device does not lock you out.

**Use a recovery code** on the passkey page takes a code. Spaces, dashes and letter case do not matter when typing it. A code that is accepted is used up, and the page then asks you to register a new passkey before the sign-in continues; replacing the recovery codes is refused until that new passkey exists. An unknown or spent code is refused with "The server did not accept the passkey or the code."

## Account page

`<public_url>/auth/account` shows your account after you sign in with a passkey. It lists your passkeys, each with the date it was added, when it was last used and its kind, and the number of unused recovery codes. The passkey you signed in with is marked "signed in with this one".

A passkey whose key is ML-DSA-87 or ML-DSA-65 is marked "post-quantum", and every other passkey, such as an ES256 or EdDSA one, "classic, not post-quantum". The server accepts classic passkeys unless the account refuses them: after you choose **Refuse classic passkeys** on this page, they cannot sign in and none can be added until you choose **Accept classic passkeys again**. Your authenticator picks the key type when it creates a passkey. The server lists ML-DSA-87 and ML-DSA-65 first, so an authenticator that supports them creates a post-quantum passkey. Any other creates a classic one, or none when the account refuses classic passkeys or the server's operator lets it register post-quantum passkeys only. To move to post-quantum passkeys, add one with **Add a passkey** and sign in with it before you remove a classic passkey, since an authenticator without ML-DSA cannot create one.

- **Add a passkey** registers another passkey for the account. A passkey the account already holds is refused with "This passkey is registered already."
- **Remove** deletes a passkey from the account at once, without asking. The page offers it on every passkey except the one you signed in with, and only while another passkey the account accepts remains. To remove the one you signed in with, sign in again with another. After a sign-in with a recovery code, nothing is removed until you registered the new passkey the page asks for; that passkey then counts as the one you signed in with, and the lost ones can be removed. Removing deletes only the server's record: the passkey stays in your password manager, phone or security key, where you delete it yourself, and it no longer signs you in to this server.
- **Replace the recovery codes** creates ten new codes, shows them once and makes the earlier codes unusable.

The page keeps its sign-in for five minutes. After that, sign in on it again.

## Account events

The server records every account creation, passkey sign-in, recovery-code sign-in, added passkey, removed passkey and replacement of the recovery codes in a hash chain of the account's own events, and also as `auth.passkey` events in its [audit trail](../self-hosting/audit.md), including refused passkey sign-ins and refused recovery codes. A refused removal is not in the account's chain; the audit trail records it as `request.refused`.
