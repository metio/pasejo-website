---
title: "Install the CLI"
description: "Signed release binaries for Linux, macOS and Windows, or cargo install."
weight: 1
aliases:
  - /installation/cli/
---

Every release of pasejo publishes the CLI as archives on the
[releases page](https://github.com/metio/pasejo/releases), together with a
`SHA256SUMS` file signed with cosign keyless. Releases carry calendar versions
such as `2026.11.26`.

> [!IMPORTANT]
> pasejo relies on the [age crate](https://crates.io/crates/age), which is itself in
> beta and not intended for production use. pasejo is therefore not intended for
> production use either.

## Release archives

| Platform | Archive |
|---|---|
| Linux x86_64 | `pasejo-x86_64-unknown-linux-gnu.tar.gz`, `pasejo-x86_64-unknown-linux-musl.tar.gz` |
| Linux aarch64 | `pasejo-aarch64-unknown-linux-gnu.tar.gz`, `pasejo-aarch64-unknown-linux-musl.tar.gz` |
| macOS | `pasejo-x86_64-apple-darwin.tar.gz`, `pasejo-aarch64-apple-darwin.tar.gz` |
| Windows x86_64 | `pasejo-x86_64-pc-windows-msvc.zip`, `pasejo-x86_64-pc-windows-gnu.zip` |
| Windows ARM64 | `pasejo-aarch64-pc-windows-msvc.zip` |

Each archive holds the `pasejo` binary (`pasejo.exe` on Windows), its license and
the README. Download the archive for your system and `SHA256SUMS` with its
signature bundle, then check both before you unpack:

```console {title="Verify a release"}
$ cosign verify-blob SHA256SUMS \
    --bundle SHA256SUMS.bundle \
    --certificate-identity-regexp '^https://github.com/metio/pasejo/.github/workflows/release.yml@' \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com
Verified OK
$ sha256sum --ignore-missing -c SHA256SUMS
./pasejo-x86_64-unknown-linux-musl.tar.gz: OK
```

The first command proves that the checksum file came from pasejo's release
workflow, the second that the archive matches it. Unpack the archive and put
`pasejo` on your `PATH`:

```console
$ tar -xzf pasejo-x86_64-unknown-linux-musl.tar.gz
$ ./pasejo --version
pasejo 2026.11.26
```

## Windows

pasejo is not available through winget. Install it from the zip archive for
your processor: `pasejo-x86_64-pc-windows-msvc.zip` for most computers,
`pasejo-aarch64-pc-windows-msvc.zip` for Windows on ARM. The archive has no
installer; it holds `pasejo.exe`, the license and the README.

`cosign verify-blob` checks `SHA256SUMS` on Windows with the same arguments as
above. PowerShell compares the archive with its line in the file:

```powershell {title="Check the archive in PowerShell"}
$expected = ((Select-String -Path SHA256SUMS -Pattern 'pasejo-x86_64-pc-windows-msvc.zip').Line -split '\s+')[0]
(Get-FileHash pasejo-x86_64-pc-windows-msvc.zip -Algorithm SHA256).Hash -eq $expected
```

The second line prints `True` when the archive matches. Then extract
`pasejo.exe` into a folder of its own and add that folder to the `PATH` of your
user account, so that new terminals find `pasejo`:

```powershell {title="Install pasejo.exe for the current user"}
$dir = Join-Path $env:LOCALAPPDATA 'Programs\pasejo'
Expand-Archive pasejo-x86_64-pc-windows-msvc.zip -DestinationPath $dir -Force
$path = [Environment]::GetEnvironmentVariable('Path', 'User')
[Environment]::SetEnvironmentVariable('Path', "$path;$dir", 'User')
```

Open a new terminal afterwards and run `pasejo --version`. The folder
`%LOCALAPPDATA%\Programs\pasejo` is an example; any folder works, including one
whose path holds spaces or non-ASCII characters.

### Authenticode and SmartScreen

The release workflow signs `pasejo.exe` with Authenticode when a code-signing
certificate is configured for it. The Windows binaries on the releases page
carry no Authenticode signature at present, so the file's properties show no
digital signature, `Get-AuthenticodeSignature .\pasejo.exe` reports `NotSigned`,
and Windows SmartScreen may warn when you start a `pasejo.exe` downloaded with a
browser. The cosign signature over `SHA256SUMS` together with the checksum
check above is what proves that the archive came from pasejo's release workflow.

## Cargo

The release workflow also publishes the CLI to [crates.io](https://crates.io/crates/pasejo):

```shell
cargo install pasejo
```

## Next steps

- [Quickstart](../../get-started/quickstart.md): a first store and secret.
- [Enable shell completions](how-to-enable-shell-completions.md).
- [Upgrading](../../self-hosting/upgrading.md): what to do when a release needs more than a new binary.
