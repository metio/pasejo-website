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
| Windows | `pasejo-x86_64-pc-windows-msvc.tar.gz`, `pasejo-x86_64-pc-windows-gnu.tar.gz`, `pasejo-aarch64-pc-windows-msvc.tar.gz` |

Each archive holds the `pasejo` binary, its license and the README. Download the
archive for your system and `SHA256SUMS` with its signature bundle, then check
both before you unpack:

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

## Cargo

The release workflow also publishes the CLI to [crates.io](https://crates.io/crates/pasejo):

```shell
cargo install pasejo
```

## Next steps

- [Quickstart](../../get-started/quickstart.md): a first store and secret.
- [Enable shell completions](how-to-enable-shell-completions.md).
- [Upgrading](../../self-hosting/upgrading.md): what to do when a release needs more than a new binary.
