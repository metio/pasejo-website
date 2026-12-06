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

## 2026.12.10

pasejo-server, the CLI, the browser console and the Kubernetes bridge sign only
with [composite ML-DSA-87 and ECDSA P-384 keys](../organizations/composite-signatures.md).
Device keys, checkpoint pins, sessions and membership logs made with Ed25519 or
ML-DSA-65 keys no longer verify, so every device registers again and every
organization on the server is created again with `pasejo org create` or the
browser console. Clients of this release cannot read the stores of an
organization created before, so copy out what you still need from them before
you upgrade the server.

The server applies its database migration on start and derives its new
checkpoint key from the same master key; its configuration stays as it is.
`pasejo-server import --source-key` accepts only a composite key, so an archive
exported by a server of an earlier release cannot be imported.

The CLI names an old device key or checkpoint pin:

```text
The device's signing key at <path> is not a composite ML-DSA-87 and ECDSA P-384 key, which this pasejo requires. Register the device again: run 'pasejo server logout --forget' and then 'pasejo server login'.
The checkpoint key pinned for <url> is not a composite ML-DSA-87 and ECDSA P-384 key, which this pasejo requires. Register the device again: run 'pasejo server logout --forget <url>' and then 'pasejo server login <url>'.
```

Register the device again, then create or join the organization anew, and drop
the registrations of the old organization's remote stores:

```sh
pasejo server logout --forget <url>
pasejo server login <url>
pasejo org join <url> <organization> --fingerprint <fingerprint>
pasejo store remove <old remote store>
```

The browser console refuses the server with "Verification failed, so nothing is
shown: the server's checkpoint key differs from the pinned one", because it
pinned the old checkpoint key. Delete the browser's site data for the server and
open the console again: it pins the new key and creates a new device, which
needs approval.

The bridge refuses its old device file; create new keys with
`pasejo-bridge keygen` and approve the new device as
[Device files in another format](../integrations/external-secrets.md#device-files-in-another-format)
describes. Paper device files of the old format are refused as not a paper key
file; create new ones with `pasejo org paper-device create` in the new
organization.

The browser host speaks protocol version 4, in which the extension names the
page of a search or a fill by its origin instead of its hostname. A copy of the
[browser extension](../clients/browser-extension/_index.md) built from
pasejo-web-extension before commit
[`adccbd3`](https://github.com/metio/pasejo-web-extension/commit/adccbd3)
accepts only versions 2 and 3 and refuses the new host. Rebuild the extension
from its current `main` and load it again before you upgrade the CLI; that build
accepts hosts of protocol 2, 3 and 4, so it also accepts the hosts of earlier
releases.

A page served over `http` fills only from URL fields stored with an explicit
`http://`. A secret for a router, an appliance or a development server on
`http://localhost` whose URL field is stored for `https://` or without a scheme
stops filling on that page; change the field to `url: http://…`, as
[Sites served over http](../clients/browser-extension/everyday-use.md#sites-served-over-http)
describes.

## 2026.12.4

The browser host speaks protocol version 3, which adds the `policy_forbidden` error
the host answers when an [organization policy](../organizations/policies.md) refuses a request. A copy of the
[browser extension](../clients/browser-extension/_index.md) built from
pasejo-web-extension before commit
[`27dc9a2`](https://github.com/metio/pasejo-web-extension/commit/27dc9a2)
accepts only version 2 and refuses the new host. Rebuild the extension from its
current `main` and load it again before you upgrade the CLI; that build accepts
hosts of protocol 2 and 3, so it works with the release before this one as well.
