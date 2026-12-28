---
title: "Reference"
description: "The languages of the browser console and the refusals and errors it shows."
weight: 2
---

Sign-in is described under [Browser console](_index.md), and the tabs under
[Everyday use](everyday-use.md).

## Language

The console shows its text in the first language of the browser's preferred languages (`navigator.languages`) that it supports: English, German, Spanish, French, Italian, Japanese, Korean or Chinese, the same eight languages as the CLI. Only the language part of a preference counts, so `de-AT` selects German. Without a supported preference, and for any text a translation lacks, it uses English. Dates follow the chosen language. The server's passkey pages choose their language the same way.

## Refusals and errors

When the server or the console's own checks refuse something, the console shows the reason in place of the screen or section that needed it:

| Message | Cause |
|---|---|
| "Verification failed, so nothing is shown: …" | The membership log, a store index or the audit trail did not verify. |
| "This organization uses a newer pasejo than this copy of the console. Reload the page to load the current console." | The membership log holds an entry of a kind this copy of the console does not know, which a newer pasejo wrote. |
| "The organization's policy {policy} forbids this." | The server refused the request under one of the organization's [policies](../../organizations/policies.md#policies-the-server-enforces), for example `allowed_networks` for a request from an address outside the allowed networks; `{policy}` is the policy key. |
| "The server's operator requires a stricter value of {key}." | An admin set a setting or policy looser than the server's [operator layer](../../organizations/policies.md#policy-layers) allows. |
| "The list has to contain the address this browser connects from. Otherwise you would lock yourself out." | The new `allowed_networks` leave out the address the change comes from. |
| "The server does not accept the value of {keys}." | A policy the server enforces has a value it cannot read, such as an address range that is none. |
| "{key} does not accept this value." | A policy's value is outside its range or not of its kind. |
| "The oldest accepted client cannot be newer than this server, …" | `min_client_version` names a release newer than the server's. |
| "The organization's plan allows no more of this. An admin can change the plan." | The organization's [plan](../../self-hosting/plans.md) limit is reached. |
| "The organization's subscription lapsed. It is read-only until it is paid again." | The organization's subscription lapsed. |
| "The organization's subscription lapsed, and today's updates of existing entries are used up. More are possible tomorrow, or as soon as it is paid again." | A lapsed organization used up the updates of existing entries the server allows per day. |
| "The organization is disabled because its subscription lapsed. Only its data export remains." | The organization is disabled after its subscription lapsed. |
| "You may not see this." | Any other refusal of access by the server. |
| "Only admins and auditors read the audit log." | A member without the admin or auditor role opened the audit log. |

Anything else appears as "Something went wrong: …" with the error's message.
