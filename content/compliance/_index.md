---
title: "Compliance"
description: "Which controls of ISO/IEC 27001, SOC 2, NIST SP 800-53, BSI IT-Grundschutz, NIS2, DORA and PCI DSS pasejo helps an organisation meet, and what the organisation does itself."
weight: 80
---

pasejo holds no certification, attestation or audit report against any framework. The frameworks below certify, attest or regulate organisations, never a piece of software, so whether a control is met depends on how your organisation runs pasejo and on the policies, records and processes around it. For each framework, pasejo's features support the technical side of some controls, and your organisation does the rest.

Nothing here is legal advice, and none of it replaces your auditor's or lawyer's judgement on how a framework applies to your organisation.

## Scope

Every feature cited for a control is part of pasejo release 2026.11.26, the release the [command pages](../commands/_index.md) show. Organization policies are on pasejo's main branch only; see [Features on the main branch](#features-on-the-main-branch).

pasejo relies on the age crate, which is itself in beta, and is therefore not intended for production use. An organisation that relies on pasejo for a control has to weigh that in its own risk assessment.

Most controls concern [organizations](../organizations/_index.md) on a [pasejo-server](../self-hosting/server.md) you run yourself: roles, store grants, device approval, access reviews and the [audit trail](../self-hosting/audit.md) exist only there. A [file store](../get-started/concepts.md#store) offers encryption to a list of recipients and nothing else: no sign-in, no per-person access rights and no record of who read what, beyond the history of the repository you keep it in.

## Frameworks

| Framework | What it governs |
|---|---|
| [ISO/IEC 27001](iso-27001.md) | The information security management system of any organisation, certified by an accredited body |
| [SOC 2](soc-2.md) | A service organisation's controls, attested in a report by a CPA firm |
| [NIST SP 800-53](nist-800-53.md) | Security and privacy controls for information systems, mandatory for US federal systems |
| [BSI IT-Grundschutz and C5](bsi.md) | The German federal office's baseline protection methodology and its cloud criteria catalogue |
| [NIS2](nis2.md) | Cybersecurity risk-management measures of essential and important entities in the EU |
| [DORA](dora.md) | ICT risk management of financial entities in the EU |
| [PCI DSS](pci-dss.md) | Protection of payment card data by everyone who stores, processes or transmits it |

[Cryptography](cryptography.md) lists the algorithms pasejo uses and where they fall short of approved-algorithm lists such as FIPS 140-3.

## What your organisation does itself

Every framework above asks for the following, and pasejo does none of it for you:

- **Run the server securely.** Harden the host, the network and the database, terminate TLS, keep the operating system's clock synchronised, and apply pasejo releases. See [pasejo-server](../self-hosting/server.md) and [Operations](../self-hosting/operations.md).
- **Back up and test restores.** Back up the server's database and keep a copy of the [master key](../self-hosting/server.md#master-key) offline. Set a [recovery recipient](../commands/pasejo-cmd-org.md#recovery), keep its identity offline, and rehearse `pasejo org recover`.
- **Manage identities at the identity provider.** pasejo signs people in through your OpenID Connect provider, so multi-factor authentication, password rules, account lifecycle and verified email addresses are configured there.
- **Run pending actions.** Key rotations after somebody loses access, SCIM changes, expired grants and revoke decisions of access reviews wait under `pasejo org actions` until a person or a scheduled job on an admin's device runs `pasejo org actions --run`. See [Pending actions](../organizations/console.md#pending-actions).
- **Review access.** Open [access reviews](../commands/pasejo-cmd-org.md#access-reviews) on the schedule your policy requires and act on their decisions.
- **Change exposed credentials at their source.** Rotating a store's keys hides later changes from a removed person; it does not change the passwords they already read. `pasejo store rotation EMAIL` lists what they read, and somebody has to change those credentials in the systems they belong to.
- **Keep and analyse the audit trail.** Choose a [retention period](../self-hosting/audit.md#retention), export events to your log management through [stdout](../self-hosting/audit.md#export-to-stdout) or the [webhook](../self-hosting/audit.md#webhook), review them, and run [`pasejo audit verify`](../self-hosting/audit.md#verification).
- **Protect devices and identities.** Decide whether identities have to be passphrase-protected or kept on hardware keys, compare device fingerprints before approving, and revoke lost devices.
- **Write the policies and keep the records.** Access control policy, cryptography policy, risk assessment, training and the evidence an auditor asks for are documents and processes of your organisation.

## Features on the main branch

Organization [policies](../organizations/policies.md) are on pasejo's main branch and are not part of release 2026.11.26. Once released, they add technical controls several frameworks ask for: `clipboard_allowed`, `export_allowed` and `stdout_reveal_allowed` restrict how values leave a device, `key_protection` and hardware [attestation](../organizations/devices.md#hardware-attestation) require device keys in secure hardware, `allowed_networks` restricts where an organization may be reached from, and `min_client_version` keeps outdated clients from releasing values.
