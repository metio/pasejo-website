---
title: "Hosted service"
description: "pasejo-server run by metio at app.pasejo.org: sign up with a passkey, pay per seat, and keep the same end-to-end encryption as on a server you run yourself."
weight: 55
---

The hosted service at app.pasejo.org is `pasejo-server` run by metio, for people and teams who want remote stores, organizations and the audit trail without running a server. The service holds no key that decrypts a secret, a secret name or a store name, exactly like a server you run yourself: every client encrypts on its own device, and only devices your organization approved receive the keys.

> [!IMPORTANT]
> The hosted service is not open yet. A private beta for invited testers comes first. Everything in this section describes the service as it is designed, and details can change before it opens. pasejo relies on the [age crate](https://crates.io/crates/age), which is itself in beta, so the hosted service is not intended for production use either.

## How it differs from self-hosting

The hosted service runs the same server, built from the same repository and under the same AGPL-3.0-or-later license. `GET /v1/server` and the console's footer name the commit a deployment was built from. The [command line](../clients/cli/_index.md), the [Android app](../clients/android/_index.md) and the [browser console](../clients/console/_index.md) connect to it as to any other pasejo server, and the [organization](../organizations/_index.md) features work the same way.

| | Hosted service | Self-hosted server |
|---|---|---|
| Who runs the server | metio | you |
| Sign-in | [passkeys](account.md), registered by each person | your OpenID Connect provider; passkeys are on pasejo's main branch |
| Joining an organization | [invitations](organizations.md#invitations) | [SCIM or auto-join](../organizations/members.md) |
| Paying | a subscription per seat, sold through Paddle | nothing |
| Machine users, CI jobs and the [External Secrets bridge](../integrations/external-secrets.md) | not offered at first | yes |
| Leaving | [export the organization](export.md) and import it into your own server | not needed |

Organizations that need their own identity provider, SCIM provisioning, machine sign-in or the Kubernetes bridge run their own server, because the hosted service adds them only in a later phase; see [Self-hosting](../self-hosting/_index.md).
