---
title: "Early access to the hosted service"
description: "Request early access to create an organization on the hosted service, and what the operator's answer means."
weight: 6
---

Organizations on the hosted service are created by invitation while it is in early access. A signed-in account that may not create an organization asks for early access in the [browser console](../clients/console/_index.md), and the operator grants or declines the request. A granted account creates its organization in the console like on any other server.

## Request

Sign in to the console with a [passkey](account.md#signing-in). An account without an organization sees the console's first screen; where the account may not create one yet, it says:

> This service is in early access: organizations are created by invitation. Request early access, and the operator lets your account create one.

"A note for the operator (optional)" takes up to 280 characters without control characters, for example who you are or what the organization is for. **Request early access** sends the request, and the console answers "Requested early access." Each account holds one request. A request that waits for the operator cannot be sent again, and an account that may create organizations already has nothing to request.

## Answer

The service collects no email address, so it sends no message when the operator decides. The console shows where the request stands each time you sign in:

| State | What the console shows |
|---|---|
| waiting | "Your request for early access is waiting for the operator. Come back later: once it is granted, you can create your organization here." |
| declined | "Your request for early access was declined. You can ask again.", with the request form |
| granted | "Your request for early access was granted.", above the form that creates an organization |

A declined request can be sent again; the new request replaces the declined one. Granting gives the account a founding grant, as the operator of a self-hosted server does with founding grants. An account holding a grant reads as granted whether or not it asked, and when the operator takes the grant back, its request reads as declined.

## Invitation only

Unless its operator sets the Worker variable `FOUNDING` to `open`, the service creates organizations only for accounts with a founding grant. Any other value, and no value at all, keeps it invitation only. With `open`, an account that holds a paid subscription not yet paying for an organization creates one as well, and an account with neither sees the request form.
