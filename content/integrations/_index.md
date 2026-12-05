---
title: "Integrations"
description: "pasejo with other tools: environment variables through fnox, secrets in Kubernetes through External Secrets Operator, and the secrets a secretspec.toml declares through secretspec."
weight: 40
---

Other tools read secrets from pasejo stores, through the command line or from a
pasejo server.

- [fnox plugin](fnox-plugin.md): give commands environment variables from a
  pasejo store through fnox.
- [External Secrets bridge](external-secrets.md): serve secrets of remote stores
  to Kubernetes through pasejo-bridge and External Secrets Operator.
- [Use pasejo with secretspec](how-to-use-pasejo-with-secretspec.md): resolve the
  secrets a `secretspec.toml` declares from pasejo stores.
