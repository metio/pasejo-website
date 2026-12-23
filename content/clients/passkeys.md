---
title: "Use passkeys"
description: "Keep passkeys in pasejo stores, sign in with them in the browser, decide which stores accept them and what sharing one means."
weight: 6
---

A pasejo store can hold passkeys next to secrets and one-time passwords. The
[browser extension](browser-extension/everyday-use.md#passkeys) saves a passkey
when a website registers one and signs in with it later; the
[pasejo passkey](../commands/pasejo-cmd-passkey.md) command lists and removes
them and decides which stores accept them. Every reader of a store can sign in
with its passkeys, so by default only a store a single person reads accepts new
ones.

## Stored passkeys

A stored passkey is a WebAuthn credential: the relying party identifier (the
website's domain, such as `example.com`), a credential identifier, the user
handle and user name the website sent, the key's algorithm (ML-DSA-87,
ML-DSA-65, ES256 or EdDSA), the private key and the time it was created. It
sits in the store under a name, usually the name of the login it belongs to,
and is encrypted with the rest of the store.

pasejo's passkeys are synced passkeys. Every registration and every sign-in
marks the credential as backup eligible and backed up, the signature counter
stays 0, and the registration carries no attestation (format `none`) and the
same AAGUID from every pasejo client. The private key never leaves
`pasejo browser host`: the extension receives the signature and the public key,
nothing else.

A store holding passkeys or a passkey setting is written in a newer store format.
pasejo versions without passkeys refuse to read such a store instead of
rewriting it without its passkeys, so everybody who reads a store with passkeys
needs a pasejo that knows them.

## Sources of passkeys

- **Registration on a website.** With passkeys turned on in the browser
  extension, a website's registration opens a pasejo window in which you pick
  the store and the name. The host creates a passkey of the first algorithm in
  the website's list among ML-DSA-87, ML-DSA-65 and ES256, so a website that
  lists ML-DSA first gets a post-quantum passkey, and writes it to the store
  before the website receives the registration, so the website never holds a
  passkey the store lacks.
- **Import from Bitwarden.** `pasejo import bitwarden` keeps a login's passkey
  under the login's name when it is a single ES256 passkey; see
  [Migrate from Bitwarden](../migrations/migrate-from-bitwarden.md#passkeys).
- **Migration to a server.** `pasejo store migrate` carries the passkeys and the
  passkey setting of a store file into a new remote store; see
  [Migrate a store to a server](cli/how-to-migrate-store.md).

`pasejo export bitwarden` leaves passkeys out unless you pass `--passkeys`, and
names what it left out:

```console
$ pasejo export bitwarden --store personal --out bitwarden.json
Warning: the export contains every secret in plaintext.
These passkeys are not part of the export; pass --passkeys to export them with their private keys: example.com
Wrote the export to 'bitwarden.json'
$ pasejo export bitwarden --store personal --passkeys --out bitwarden.json
Warning: the export contains every secret in plaintext.
Warning: the export holds the private keys of 1 passkeys. Anybody holding it can sign in with them.
Wrote the export to 'bitwarden.json'
```

Bitwarden stores only ES256 passkeys, so `--passkeys` leaves every other
passkey, ML-DSA and EdDSA alike, out of the export and names it in a warning. The Google CSV export has no
passkeys at all.

## Passkey list and removal

`pasejo passkey list` prints each passkey's name, relying party and user name.
It never prints the private key, and for a store on a pasejo server it reads only
the store's lookup data:

```console
$ pasejo passkey list --store personal
example.com  example.com  alice@example.com
```

`pasejo passkey remove` asks before it removes a passkey; `--force` skips the
question. Removing a passkey from the store does not delete it at the website:

```console
$ pasejo passkey remove --store personal --force example.com
Removed the passkey 'example.com'. The relying party still accepts it until you delete it in your account there.
```

Delete the passkey in your account settings at the website as well, or anybody
holding a copy of the store from before the removal can still sign in with it.

## Logins and their policies

A passkey belongs to the login of the same name in its store, and that login's
[fill policy](browser-extension/everyday-use.md#filling-a-credential) applies to it.
A passkey without a login of its name has the default policy.

| Field in the login | Effect on the passkey |
|---|---|
| `pasejo-fill: never` | The passkey is never offered. |
| `pasejo-fill: exact-host` | The passkey is offered only on a page whose host is the relying party itself, not on its subdomains. |
| `pasejo-confirm: always` | The extension asks before it signs in with the passkey. |

## Origins and relying parties

A page may use a passkey when the page's host is the passkey's relying party or a
subdomain of it, so a passkey for `example.com` works on
`https://login.example.com`. The relying party is never a public suffix such as
`co.uk`, the page must be served over `https`, or over `http` on `localhost` and
its subdomains, and IP addresses never qualify. Both the extension and the host
check this, the host with the public suffix list, so an extension that skipped the
check would still receive nothing for a foreign origin. WebAuthn's Related Origin
Requests are not followed: a page on another domain that the relying party lists
as related gets no passkey from pasejo.

When no store holds a passkey for the page's relying party, the host compares the
page's host with the relying parties of the stored passkeys and names the ones it
could be mistaken for, by the rules of the extension's
[look-alike warnings](browser-extension/everyday-use.md#look-alike-warnings).

Each sign-in is recorded in the browser extension's release log before the
signature reaches the page, with the relying party in the domain column and
`passkey` as the kind:

```console
$ pasejo browser log
Time	Domain	Store	Secret	Caller	Kind
2026-12-05T13:00:07Z	example.com	personal	example.com	chrome-extension://abcdefgh/	passkey
```

## Passkeys in shared stores

A passkey in a store is a credential every reader of the store holds: each of
them can sign in to the website as you, and taking a reader off the store does not
take the passkey back, because they may have kept a copy. Only registering a new
passkey at the website and deleting the old one there ends their access.

`pasejo passkey setting` shows whether a store accepts new passkeys. Without a
setting, a store accepts them while a single person reads it, and refuses them
once more than one person does:

```console
$ pasejo passkey setting --store personal
The store has no passkey setting and accepts passkeys while a single person reads it.
$ pasejo passkey setting --store team
The store has no passkey setting and refuses passkeys because more than one person reads it.
```

The readers of a store file are its recipients; a person who is a recipient with
two keys counts twice, because the file does not say whose keys they are. The
readers of a store on a pasejo server are the people holding a grant on it now.

A team that wants to share a passkey, for example the account of a shared service,
sets `allow` on its store. `refuse` keeps new passkeys out of a store whoever reads
it, and `default` removes the setting:

```console
$ pasejo passkey setting allow --store team
The store accepts passkeys.
$ pasejo passkey setting refuse --store personal
The store refuses new passkeys.
$ pasejo passkey setting default --store personal
The store has no passkey setting and accepts passkeys while a single person reads it.
```

The setting decides only about new passkeys. Passkeys already in a store stay
there when a second reader is added, and the extension's registration and
`pasejo import bitwarden` refuse to add more. An import into a store that accepts
passkeys and has more than one reader warns that each reader can sign in with the
imported passkeys:

```console
$ pasejo import bitwarden --store team bitwarden.json
Error: The store refuses passkeys, so nothing was written: example.com. A passkey in a store is a credential every reader holds; run 'pasejo passkey setting allow' only if every reader may hold it.
$ pasejo passkey setting allow --store team
The store accepts passkeys.
$ pasejo import bitwarden --store team bitwarden.json
Warning: more than one person reads this store, and each of them can sign in with these passkeys: example.com. Removing a reader does not take a passkey back; only registering a new passkey at the relying party and deleting the old one there does.
Secrets imported: 1
```

Removing a passkey is always possible, whatever the setting. When `pasejo store merge` joins two
versions of a store file that changed the setting differently, the more
restrictive value wins, so a merge never opens a store to passkeys that either
version refused.

### Readers who lost access

For a store on a pasejo server, `pasejo store rotation USER` lists what a user who
lost access could still know. It lists every passkey of the store whether or not
the server saw the user fetch it, because a reader could read every passkey while
their access lasted. Each one appears as "NAME: passkey at RP. Register a new
passkey there and delete this one; pasejo cannot take it back.", with the
passkey's name and relying party.

The rotation list of the [browser console](console/everyday-use.md#stores-and-rotation-lists)
marks the same entries with "a passkey: every reader could sign in with it until
a new passkey replaces it at its relying party".

## Limits

- pasejo creates ML-DSA-87, ML-DSA-65 and ES256 passkeys. The browser extension
  takes a registration only when the website's list includes ES256, even when it
  lists ML-DSA as well, and leaves any other registration to the browser's own
  authenticator.
- The host cannot verify the person at the computer, so a sign-in never reports
  user verification. Websites that require it get the browser's own
  authenticator instead.
- The signature counter stays 0, so a website cannot use it to notice a copied
  passkey.
- The extension answers requests of the top-level page only, never of frames, and
  leaves passkey suggestions in the browser's autofill (conditional mediation) to
  the browser.
