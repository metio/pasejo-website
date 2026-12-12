---
title: "Integrations"
description: "pasejo with other tools: environment variables through fnox and varlock, secrets in Kubernetes through External Secrets Operator, the secrets a secretspec.toml declares through secretspec, and secrets in OpenTofu and Terraform configurations through the pasejo provider."
weight: 40
---

Other tools read secrets from pasejo stores, through the command line or from a
pasejo server.

- [fnox plugin](fnox-plugin.md): give commands environment variables from a
  pasejo store through fnox.
- [varlock plugin](varlock-plugin.md): load the variables a `.env.schema`
  declares from pasejo stores through varlock.
- [External Secrets bridge](external-secrets.md): serve secrets of remote stores
  to Kubernetes through pasejo-bridge and External Secrets Operator.
- [Use pasejo with secretspec](how-to-use-pasejo-with-secretspec.md): resolve the
  secrets a `secretspec.toml` declares from pasejo stores.
- [OpenTofu provider](opentofu-provider.md): read secrets into OpenTofu and
  Terraform configurations, kept out of the state by an ephemeral resource.
