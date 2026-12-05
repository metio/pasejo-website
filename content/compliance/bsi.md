---
title: "BSI IT-Grundschutz and C5"
description: "The IT-Grundschutz requirements and the C5 criterion pasejo supports, and the password-manager requirement of ORP.4.A8 that the organisation has to assess."
weight: 5
---

The German Federal Office for Information Security (BSI) publishes the IT-Grundschutz-Kompendium, against which organisations are certified under ISO 27001 on the basis of IT-Grundschutz, and the C5 catalogue for cloud services. pasejo can support the requirements below; requirement identifiers and titles follow the Kompendium, Edition 2023, and C5:2020. One requirement, ORP.4.A8, restricts how password managers may synchronise, and your organisation has to decide how it applies to the way you run pasejo.

## IT-Grundschutz

### ORP.4.A2 Einrichtung, Änderung und Entzug von Berechtigungen

**What pasejo provides:** Store grants and organization roles as signed log entries, expiring grants, [SCIM provisioning](../organizations/members.md#scim-provisioning), and key rotation after access ends.

**What your organisation does:** Document the authorisation process and run the pending actions.

### ORP.4.A4 Aufgabenverteilung und Funktionstrennung

**What pasejo provides:** Separate admin, approver and auditor roles, and two-admin approval of role, setting and recovery changes.

**What your organisation does:** Assign the roles and turn on two-admin approval.

### ORP.4.A8 Regelung des Passwortgebrauchs

**What pasejo provides:** One store for many distinct credentials, [generated passwords](../clients/cli/how-to-add-secret.md#generate-a-secret), and an encrypted place for emergency deposits.

**What your organisation does:** Regulate password use, and assess pasejo against the password-manager sentences described below.

### ORP.4.A21 Mehr-Faktor-Authentisierung

**What pasejo provides:** Sign-in through your identity provider, a device key that signs every request, and identities on hardware keys through age plugins.

**What your organisation does:** Enforce multi-factor authentication at the identity provider.

### ORP.4.A24 Vier-Augen-Prinzip für administrative Tätigkeiten

**What pasejo provides:** Two-admin approval (`pasejo org settings --two-admin true`).

**What your organisation does:** Turn it on and keep at least two admins.

### CON.1 Kryptokonzept

**What pasejo provides:** Client-side encryption with the algorithms listed in [Cryptography](cryptography.md).

**What your organisation does:** Record pasejo's algorithms and key custody in your crypto concept and assess them.

### OPS.1.1.5 Protokollierung

**What pasejo provides:** The hash-chained [audit trail](../self-hosting/audit.md), its export, and verification by clients.

**What your organisation does:** Collect, protect and evaluate the events.

### Password managers under ORP.4.A8

ORP.4.A8 says that the use of a password manager should be considered, and that password-manager functions or plug-ins which synchronise passwords through third parties' online services, or transmit them to third parties in other ways, must be deactivated. The same requirement says that passwords must be known only to the user personally.

Whether pasejo falls under the synchronisation sentence depends on where its data goes and is a question for your auditor. Remote stores live on a pasejo-server you run yourself and reach it only encrypted. A file store synchronised through [hooks](../clients/cli/how-to-use-hooks.md), for example to a Git repository on a hosted service, sends the encrypted file to whoever runs that service. Credentials that a team shares in a store are known to more than one person, which the requirement's rule on personal passwords does not foresee; record why a shared credential exists and who may read it.

## C5

C5 criteria apply to cloud service providers. For a cloud service built on pasejo-server, C5:2020 CRY-03 asks that data be encrypted during storage and that the keys used for it be known only to the cloud customer. pasejo-server never holds a key that decrypts a value or a name, so the keys stay with the customer's devices and recovery recipient; the provider still has to establish the procedures CRY-03 asks for and have them assessed.
