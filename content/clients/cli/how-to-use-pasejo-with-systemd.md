---
title: "Use pasejo with systemd"
description: "Pull every store when you log in."
weight: 17
aliases:
  - /guides/how-to-use-pasejo-with-systemd/
---

In case you want to automatically update your store(s) whenever your computer boots, try the following systemd service which activates after you have logged in to your computer:

```ini
[Unit]
Description=Update pasejo stores
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/bin/pasejo hook run --all --pull
RemainAfterExit=false

[Install]
WantedBy=default.target
```

Adjust the path to `pasejo` to the one used on your system. See `pasejo hook run --help` for all available options.

To hand a secret to a systemd service without the service running pasejo itself, see [Serve secrets to systemd units as credentials](how-to-serve-secrets-to-systemd-units.md).
