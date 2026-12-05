---
title: "Quickstart"
description: "Pick your client: a first store and secret on the Android app or the command line, filling from the browser extension, or an organization in the browser console."
weight: 2
---

Each client has its own short path to a first result, and each path stands on
its own. Pick the client for where you need your secrets; the
[clients overview](../clients/_index.md#which-to-choose) helps with the choice,
and you can add other clients to the same stores later.

## Android app

The app creates a store file on the phone, with nothing else to install.

1. [Install the app](../clients/android/_index.md#install) from its releases
   page. It needs Android 13 or later and a secure lock screen.
2. Open pasejo. On "Welcome to pasejo", choose **Add store**.
3. Under "Where does the store live?", find "In a file" and choose **New**.
4. Enter the "Name of the store", then tap **Choose where to save**. The
   system's document picker opens; pick a folder, for example one a sync app
   shares with your computer. The app creates its keys, asks you to
   authenticate, and opens the new store, whose only recipient is the phone.
5. Choose **Add secret**, enter a "Name" and the "Secret", whose first line is
   the password, and choose **Save**.

[Everyday use](../clients/android/everyday-use.md) continues with recipients
for your other devices, one-time codes, Git sync and the set-up for an
organization's server, and [Autofill](../clients/android/autofill.md) with
filling logins in apps and browsers.

## Browser extension

The extension fills logins into web pages in Firefox and Chromium-family
browsers. It reads the stores through the command line on the same computer.

1. Install the command line and create a store, as in the
   [command line path](#command-line). Add a secret named after the site you
   want to fill, for example `pasejo secret add example.com`, or give a secret a
   `url` field that names the site.
2. [Build the extension and load it](../clients/browser-extension/_index.md#install)
   into your browser.
3. Let the browser start the command line's host:

   ```shell
   pasejo browser install-manifest --browser firefox
   ```

   Chromium-family browsers need `--browser chrome` (or `chromium`, `edge`,
   `brave`, `vivaldi`, `opera`) and the extension's ID from the extensions page
   as `--extension-id`.
4. Open the site, click the pasejo toolbar icon or press Ctrl+Shift+L
   (⌘+Shift+L on macOS), and choose "Fill" beside the match.

[Everyday use](../clients/browser-extension/everyday-use.md) covers choosing a
store, one-time codes, look-alike warnings and stores on a pasejo server.

## Browser console

The browser console administers an organization on a
[pasejo server](../self-hosting/server.md) without installing anything. It never
shows a secret value.

1. Open the console at `<public_url>/console/` of your server; the server's root
   URL leads there as well. Choose **Sign in** and sign in with a passkey or at
   your organization's identity provider.
2. When you belong to no organization yet, the console offers "Create your
   organization". Enter the "Name of the organization" and choose
   **Create organization**, if the server lets your account create one. The
   browser becomes the organization's first device and you its admin. A browser
   never receives the keys to secret values, so enroll the Android app or the
   command line next and approve that device under "Pending actions".
3. In an existing organization, choose **Open** beside it, compare the
   fingerprint the console shows with the one an admin gives you, and choose
   **The fingerprints match**. The browser then waits for approval; choose
   **Check again** once an approver or another device of yours has approved it.

[Everyday use](../clients/console/everyday-use.md) describes the tabs of an
organization, from members and devices to pending actions, access reviews and
the audit log.

## Command line

The command line manages store files from a terminal. The commands below run in
a POSIX shell and use [age-keygen](https://filippo.io/age/age-keygen.1) 1.3 or
later for a post-quantum key.

1. [Install the command line](../clients/cli/installation.md) from the signed
   release archives or with `cargo install pasejo`.
2. Create an identity and its recipient, a store encrypted to it, and a first
   secret:

   ```shell
   # create folders for your identities and stores
   mkdir --parents ~/.local/share/pasejo/identities ~/.local/share/pasejo/stores

   # create a post-quantum age identity and write its public key next to it
   age-keygen -pq --output ~/.local/share/pasejo/identities/my-identity.age
   age-keygen -y ~/.local/share/pasejo/identities/my-identity.age > ~/.local/share/pasejo/identities/my-identity.pub

   # add a new store
   pasejo store add --path ~/.local/share/pasejo/stores/my-store --name "My Store"

   # add the identity to your store
   pasejo identity add --file ~/.local/share/pasejo/identities/my-identity.age

   # encrypt the store to the identity's public key
   pasejo recipient add --file ~/.local/share/pasejo/identities/my-identity.pub --name "My computer"

   # add a new secret to your store; pasejo asks for its value
   pasejo secret add my-secret

   # show the secret in your store
   pasejo secret show my-secret
   ```

   A new store takes post-quantum recipients (`age1pq1…`) only; for an SSH key
   or a classic age key, add `--allow-classic` to `pasejo recipient add`.

The [command line section](../clients/cli/_index.md) continues with everyday
tasks such as one-time passwords, recipients from Codeberg, GitHub or GitLab,
Git and hooks, and the [command reference](../commands/_index.md) lists every
subcommand.
