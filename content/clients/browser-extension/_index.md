---
title: "Browser extension"
description: "Fill credentials from pasejo stores, local or on a pasejo server, into web forms in Firefox and Chromium-family browsers."
weight: 3
---

The browser extension fills credentials from your pasejo stores into web forms:
store files on your computer and stores on a pasejo server. It talks over native
messaging to `pasejo browser host`, a process of the CLI that decrypts the store
again for every request. Nothing is cached, the extension itself sends nothing over
the network, and it collects no data. Its source is
[github.com/metio/pasejo-web-extension](https://github.com/metio/pasejo-web-extension).

Filling credentials and one-time codes, choosing a store, look-alike warnings
and stores on a pasejo server are described under [Everyday use](everyday-use.md),
filling sites served over `http` under
[Sites served over http](everyday-use.md#sites-served-over-http), and the release
log, the keyboard shortcut, the languages and the limits under
[Reference](reference.md).

## Install

The extension is not listed in any add-on store and has no published release.
Build it from source; `package.sh` needs only a POSIX shell, the usual file utilities and
Info-ZIP `zip`:

```shell
git clone https://github.com/metio/pasejo-web-extension
cd pasejo-web-extension
./package.sh
```

The build writes `dist/firefox/` and `dist/chromium/`. Load one of them unpacked:

- Firefox: open `about:debugging#/runtime/this-firefox`, choose "Load Temporary
  Add-on" and pick `dist/firefox/manifest.json`.
- Chromium-family browsers: open `chrome://extensions`, enable developer mode,
  choose "Load unpacked" and pick `dist/chromium/`. Copy the extension ID the page
  shows; the next step needs it.

Then register the native-messaging host, so the browser may start
`pasejo browser host`:

```shell
# Firefox
pasejo browser install-manifest --browser firefox

# Chromium-family browsers, with the ID from the extensions page
pasejo browser install-manifest --browser chrome --extension-id <id>
```

The `--browser` names are `firefox`, `chrome`, `chromium`, `edge`, `brave`,
`vivaldi` and `opera`. Browsers start the host with a reduced environment, so pass
whatever pasejo needs to find its configuration with `--env`:

```shell
pasejo browser install-manifest --browser firefox \
  --env "PASEJO_DEFAULT_STORE=work" \
  --env "PINENTRY_PROGRAM=/usr/bin/pinentry-gnome3"
```

`install-manifest` supports Linux, macOS and Windows. Safari is not supported.

### Windows

On Windows, browsers find native-messaging hosts through the registry. For each
browser, `install-manifest` writes the manifest and a `.cmd` wrapper into
`%APPDATA%\metio\pasejo\data\native-messaging\<browser>\`, as
`wtf.metio.pasejo.json` and `wtf.metio.pasejo.cmd`, and points the default value
of a key under `HKEY_CURRENT_USER` at the manifest:

| Browser | Registry key |
|---|---|
| Firefox | `HKCU\Software\Mozilla\NativeMessagingHosts\wtf.metio.pasejo` |
| Chrome | `HKCU\Software\Google\Chrome\NativeMessagingHosts\wtf.metio.pasejo` |
| Chromium | `HKCU\Software\Chromium\NativeMessagingHosts\wtf.metio.pasejo` |
| Edge | `HKCU\Software\Microsoft\Edge\NativeMessagingHosts\wtf.metio.pasejo` |
| Brave | `HKCU\Software\BraveSoftware\Brave-Browser\NativeMessagingHosts\wtf.metio.pasejo` |
| Vivaldi | `HKCU\Software\Vivaldi\NativeMessagingHosts\wtf.metio.pasejo` |
| Opera | `HKCU\Software\Opera Software\NativeMessagingHosts\wtf.metio.pasejo` |

The keys for Firefox, Chrome, Chromium and Edge follow their vendors'
documentation; the ones for Brave, Vivaldi and Opera are best-effort and have
not been checked against those browsers. Running `install-manifest` again
rewrites the files and the registry value. To unregister a browser, delete its
registry key and its folder under `native-messaging`.

The `.cmd` wrapper sets each `--env` variable with `set "KEY=VALUE"` and then
starts `pasejo.exe browser host` with the allowed extension and the arguments the
browser passes. A value containing a double quote or a line break cannot be
written that way, and `install-manifest` refuses it. Paths with spaces or
non-ASCII characters work. Point `PINENTRY_PROGRAM` at the full path of a
pinentry program through `--env`, because the host otherwise looks for
`pinentry` on the `PATH` the browser hands it:

```powershell
pasejo browser install-manifest --browser edge --extension-id <id> `
  --env "PASEJO_CONFIG=C:\Users\me\pasejo\config.toml" `
  --env "PINENTRY_PROGRAM=C:\path\to\pinentry.exe"
```

CI tests the Windows host end to end on x86_64 and ARM64 Windows: it registers
the host for Chrome, Edge and Firefox, checks the registry value, the manifest and
the wrapper, starts each wrapper through `cmd.exe` with the arguments its browser
passes, and runs queries, reveals with a one-time code, the caller check and the
release log through it. No recorded test has had a browser on Windows start the
host and fill a page, and pinentry on Windows is untested.

## Protocol version

The extension and the host agree on a protocol version and refuse to work with
each other when they differ. The host speaks version 4, and the extension
accepts versions 2, 3 and 4. Version 4 names the page of a search or a fill by
its origin, such as `https://example.com`, so the host can refuse a credential
stored for `https` on a page served over `http`; the extension sends the
hostname alone to an older host, which applies no such check. A host of version
4 answers a request without a scheme with an error, and a copy of the extension
built before pasejo-web-extension commit
[`adccbd3`](https://github.com/metio/pasejo-web-extension/commit/adccbd3)
accepts only versions 2 and 3, so update the extension together with pasejo or
before it. Against a host speaking a version it does not accept, the popup says
"Host speaks protocol N, extension speaks protocol M. Update the pasejo binary
or the extension so both ends match.", with the host's version as N and the
extension's as M; see [Upgrading](../../self-hosting/upgrading.md).

## Identities

The host has no terminal to ask for a passphrase, so it skips passphrase-protected
age identities and encrypted SSH keys. Register an unencrypted identity file,
protected by file permissions and disk encryption, or an identity on a security
key. With an identity on a YubiKey every decryption goes through the key, so you
can confirm each fill with a touch; see [Use YubiKeys](../cli/how-to-use-yubikeys.md).

## Verifying a release

The extension has no published release yet. Its release workflow publishes each
release on GitHub with `pasejo-firefox.xpi`, `pasejo-chromium.zip`, a
`SHA256SUMS` file with their hashes and `SHA256SUMS.bundle`, a cosign keyless
signature made by the workflow for the release's tag. Check the signature and the
archives, with `<version>` the release without its leading `v`:

```shell
cosign verify-blob SHA256SUMS \
  --bundle SHA256SUMS.bundle \
  --certificate-identity "https://github.com/metio/pasejo-web-extension/.github/workflows/release.yml@refs/tags/v<version>" \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
sha256sum --ignore-missing -c SHA256SUMS
```

The first command proves that the checksum file came from the release workflow
running on that tag, the second that the archives next to it match it. The
archives are reproducible, so a build of the tagged source yields the same hashes:

```shell
git clone https://github.com/metio/pasejo-web-extension
cd pasejo-web-extension
git checkout v<version>
./package.sh <version>
diff dist/SHA256SUMS /path/to/downloaded/SHA256SUMS
```

The archive bytes depend on the compressor. The release workflow uses Info-ZIP
`zip` on Ubuntu, so another zip implementation or version may produce different
hashes from identical contents.
