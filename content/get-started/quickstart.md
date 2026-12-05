---
title: "Quickstart"
description: "From an installed pasejo to a first secret in six commands."
weight: 2
---

This guide will help you get started with `pasejo`. Refer to the remaining documentation for more detailed information. We assume that `pasejo` is already installed and available in your `PATH`. Check out the [installation guide](../clients/cli/installation.md) if you haven't done so yet. Likewise, we assume that you already have an [age](https://filippo.io/age/age-keygen.1) or [SSH](https://man.openbsd.org/ssh-keygen) key generated. If you don't have one yet, see [Create age identities](../clients/cli/how-to-create-age-identity.md).

```shell
# create a folder for your store
mkdir --parents ~/.local/share/pasejo/stores

# add a new store
pasejo store add --path ~/.local/share/pasejo/stores/my-store --name "My Store"

# add an identity to your store
pasejo identity add --file ~/.local/share/pasejo/identities/my-identity.age

# add a recipient to your store
pasejo recipient add --file ~/.local/share/pasejo/recipients/my-recipient.age

# add a new secret to your store
pasejo secret add my-secret

# show the secret in your store
pasejo secret show my-secret
```

Detailed information can be found here:

- [Add a new store](../clients/cli/how-to-add-store.md): Learn how to add a new store.
- [Create age identity files](../clients/cli/how-to-create-age-identity.md): Learn how to create age identity files.
- [Create age recipient files](../clients/cli/how-to-create-age-recipient.md): Learn how to create age recipient files.
- [Add an age identity file](../clients/cli/how-to-add-identity.md): Learn how to add an age identity file to your store.
- [Add an age recipient file](../clients/cli/how-to-add-recipient.md): Learn how to add an age recipient file to your store.
- [Add a new secret](../clients/cli/how-to-add-secret.md): Learn how to add a new secret to your store.
- [Add a new one-time password](../clients/cli/how-to-add-otp.md): Learn how to add a new one-time password to your store.
- [Show a secret](../clients/cli/how-to-show-secret.md): Learn how to show a secret in your store.
