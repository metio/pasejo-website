---
title: "Upgrading"
description: "The releases that need more than a new binary, and what to run for each."
weight: 8
aliases:
  - /installation/upgrading/
---

pasejo releases on Thursdays, and its version is the date of the release run
(`2026.11.26`). Most releases need nothing beyond replacing the binaries. The
releases below change something you have to act on.

## 2026.12.4

The browser host speaks protocol version 3, which adds the `policy_forbidden` error
the host answers when an [organization policy](../organizations/policies.md) refuses a request. A copy of the
[browser extension](../clients/browser-extension/_index.md) built from
pasejo-web-extension before commit
[`27dc9a2`](https://github.com/metio/pasejo-web-extension/commit/27dc9a2)
accepts only version 2 and refuses the new host. Rebuild the extension from its
current `main` and load it again before you upgrade the CLI; that build accepts
hosts of protocol 2 and 3, so it works with the release before this one as well.
