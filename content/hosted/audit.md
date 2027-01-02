---
title: "Audit webhooks"
description: "Receive a hosted organization's audit events at your own HTTPS endpoint, signed with HMAC-SHA256 and delivered at least once."
weight: 5
---

An admin can have the hosted service post the organization's audit events to an HTTPS endpoint of their own, such as a SIEM or a log collector. Events arrive within about a minute of being recorded, signed with a secret only the organization holds, and at least once, so the receiver drops repeats by each event's `id`.

## Setting up the webhook

```sh
pasejo org webhook set https://siem.example.com/pasejo
```

When the organization has no webhook yet, the service generates its signing secret and pasejo prints it to standard output this once; the service keeps it sealed and never returns it again. Setting another URL later keeps the secret, and `pasejo org webhook rotate` generates a new one and prints it once. `pasejo org webhook show` prints the URL and when the webhook was created and its secret generated, and `pasejo org webhook remove` stops the deliveries. Only admins manage the webhook, and each change is recorded in the organization's audit trail, naming the URL's host.

The hosted service accepts only `https` URLs that name a public host: no IP addresses of private, loopback or link-local networks, no credentials in the URL, and no single-label or local names such as `localhost` or `*.internal`.

## Deliveries

A new webhook receives the events recorded from the moment it was set; its first event is its own `org.webhook.set`. Earlier events stay available through `pasejo audit log`. The webhook receives this organization's events only.

Each request is a `POST` with a JSON body holding a batch of events, `{"chain", "alert", "events"}`, and two headers: `pasejo-timestamp`, the sending time in milliseconds since the Unix epoch, and `pasejo-signature`, `sha256=` followed by the hexadecimal HMAC-SHA256 of the timestamp, a `.` and the raw body under the secret. See [Webhook](../self-hosting/audit.md#webhook) for a receiver that checks the signature.

Any 2xx answer accepts the batch. Any other answer, a redirect included, is retried with a delay that starts at one second and doubles up to five minutes. Each organization checks for new events once a minute, so events reach the endpoint within about a minute, where a self-hosted server sends them within seconds.

Delivery is at least once: a batch whose answer got lost is sent again. Every event carries an `id` of the form `<chain>:<seq>` that stays the same across retries, so a receiver drops events whose `id` it already holds.
