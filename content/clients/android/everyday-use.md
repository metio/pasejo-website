---
title: "Everyday use"
aliases:
  - /clients/android-stores/
description: "Add stores in the pasejo Android app, connect it to a server and wait for approval, lock it, manage store files and their recipients, sync stores in git repositories, show one-time codes, and forget a server or remove the device."
weight: 2
---

The Android app holds the stores of one pasejo server, store files and store
files kept in a git repository side by side, and one unlock opens all of them.
Installation, device keys and managed configuration are described under
[Android app](_index.md), and autofill under [Autofill](autofill.md).

## First run

A phone with neither a server nor a store file opens on "Welcome to pasejo",
which offers two ways in:

- **Add store** opens the [Add store sheet](#add-store-sheet).
- **Move from Google Password Manager** creates a store file and opens the
  import; see
  [Migrate from Google Password Manager](../../migrations/migrate-from-google-password-manager.md).

When managed configuration sets `server_url`, the app opens on the
[server set-up](#server-set-up) instead of the welcome screen.

## Add store sheet

The sheet "Where does the store live?" opens from **Add store** on the welcome
screen and from the **Add store** button of the stores screen. It names three
places:

| Place | What it does |
|---|---|
| "On your organization's server" | Opens the [server set-up](#server-set-up). Shown only while the phone has no server; the app holds one server at a time. |
| "In a git repository" | Sets up a store file that syncs with a git repository over SSH, with a deploy key the app creates for that store (see [Store files](_index.md#store-files)). |
| "In a file" | **Open existing** adds a [store file you already have](#existing-store-files); **New** [creates one](#new-store-files). |

## Server set-up

"Set up pasejo" asks for the values an admin of the organization gives you:

| Field | Value |
|---|---|
| "Server URL (https://…)" | The server's address. It must start with `https://` and name only the server, without a path or query. |
| "Organization identifier" | The organization the phone joins. |
| "Organization fingerprint" | The fingerprint `pasejo org create` printed when the organization was created. The app pins it when the phone joins. |
| "Checkpoint key (optional)" | When given, the server must present this checkpoint key. The app pins the server's checkpoint key either way. |

**Continue** becomes available once the first three fields are filled. The app
then creates the device keys and contacts the server. A note above the button
says whether the phone keeps the device keys inside its secure hardware or seals
them with keys kept there (see [Keys and unlocking](_index.md#keys-and-unlocking)).
Fields that managed configuration sets are filled in, locked and marked "Set by
your organization".

When the set-up fails, for example for a mistyped organization, the app names
the reason and offers **Try again**, which returns to the form with the values
entered. A server that offers people neither an identity provider nor passkeys
is refused, because the app could not sign in there; its operator has to turn
one of them on.

## Sign-in

"Sign in" opens the server's sign-in page in the browser, and the browser
returns to pasejo afterwards. You sign in at the identity provider the server
uses, or with a passkey on the server's own page. A sign-in left half-way
survives the system ending the app while the browser is in front.

The app then joins the organization ("Joining the organization…"). When the
sign-in expires later, the app offers **Sign in** again: on its own screen when
the phone has no store files, otherwise beside the store files, which stay
available.

## Approval wait

An admin approves every new device. Until then, the phone shows "Locked" with
the device's state:

| State | Text | Unlock |
|---|---|---|
| Approval pending | "This device waits for approval in *organization*." | Not available |
| Not a member | "This device is not a member of *organization*." | Not available |
| Approved | "This device is approved in *organization*." | Available |

While the device is pending or not a member, the screen shows the device
fingerprint, which the admin compares before approving, and the command an
approver runs, ready to paste:

```shell
pasejo org approve <device> --fingerprint '<device fingerprint>' --org <organization>
```

See [Fingerprints and approval](../../organizations/devices.md#fingerprints-and-approval)
for the approver's side.
The app asks the server again each time it shows the screen, for example when
you return to the app. When the server cannot be reached, the screen names the
error and keeps showing how to approve the device; **Unlock** then opens the
offline copy where the organization allows one. With store files on the phone,
**Unlock** is always available, because store files open whatever the approval
says.

## Stores list

The "Stores" screen lists the server's stores first, then the store files that
opened, then the store files that did not open. Each store file carries a line
that says what it is or what waits:

| Line | Meaning |
|---|---|
| "Store file" | A store file the phone opened. |
| "Git repository" | A store file kept in a git repository. |
| "Unsaved changes" | A change was not written to the file. The **Try again** button beside it saves again. |
| "Waiting to push" | A change to a store in a git repository is saved on the phone and goes to the repository once the phone reaches it. |
| "Server key changed, sync stopped" | The git host presented another SSH host key than the one you confirmed. The store syncs again once you compare and confirm the new key in its [Sync screen](#git-sync). |
| An error | The store file did not open, for example "The store file is not encrypted to this phone." |

A server's stores carry no line. Without any store, the list says "No store has
been shared with this device yet."

Notices above the list say when the server's stores are open from the offline
copy, when the organization requires a newer pasejo release, and when the
server's stores did not open while the store files did, with **Sign in**,
**Try again** or [**Forget server**](#forget-server) where one of them helps.
Below the list, "Stay unlocked for" chooses how long the stores stay open after
an unlock, within the limit managed configuration or the organization set (see
[Policy keys](_index.md#policy-keys)).

The top bar holds the [This phone](#this-phone-screen) button, the
[Lock](#lock) button and a menu with the import from and the export for Google
Password Manager.

## Lock

The **Lock** button in the top bar of the stores screen locks every store at
once: the server's stores and all store files. The app also locks when the
screen turns off and when the period chosen under "Stay unlocked for" ends.

A lock drops changes to store files that were not written, including a change
that collided with another device's (see
[Secrets in store files](#secrets-in-store-files)). After a lock, the app shows
"Locked" again, with the device's approval state when the phone has a server,
and **Unlock** opens all stores with one authentication. On the sealed tier it
asks once more once the phone has a
[store-file key](_index.md#store-file-key) of its own.

## Store files

### Existing store files

**Open existing** first creates the phone's keys if it has none, then shows
"Add a store file" with the phone's recipient and the command that adds the
phone to a store on your computer, each with **Copy**:

```shell
pasejo recipient add --public-key <recipient of the phone> --name '<phone model>'
```

The command encrypts the store to the phone as well. Make the updated file
reachable from the phone, for example through a sync app or a cloud folder, and
pick it with **Choose file**. A file that is not encrypted to the phone yet is
refused with that reason.

The CLI adds a post-quantum phone recipient (`age1pq1…`) only to a store whose
recipients are post-quantum, and a classic one (`age1…`) only to a store whose
recipients are classic, because age never encrypts a file to both kinds. A
store with classic recipients first moves to post-quantum recipients, with the
phone's among them; see [Store files](_index.md#store-files).

### New store files

**New** asks for the "Name of the store", then **Choose where to save** opens
the system's document picker with `<name>.age` as the file name. The app creates
an empty store whose only recipient is the phone, named after the phone model,
saves it at the chosen place and opens it. Picking a file that is already in the
list as another store is refused, because the empty store would replace its
secrets. Add your other devices as [recipients](#recipients) afterwards. A
phone with post-quantum keys creates a post-quantum store, which takes only
post-quantum recipients.

### Secrets in store files

In a store file the phone can write, the entries screen offers **Add secret**,
and an entry offers **Edit**, **Rename** and **Remove** next to **Reveal** and
**Copy password**. The first line of a secret is its password; further lines
hold fields such as `username: me`. The edit form generates passwords under the
same rules and defaults as `pasejo secret generate`. While managed configuration
forbids copying, secrets cannot be edited, because the edit field would let the
value be copied.

Every change is saved to the file at once. When the write fails, the store
shows "Your changes are not saved yet" with the reason, and the stores list
marks it "Unsaved changes"; **Try again** saves again. When the file changed
elsewhere in the same entries, "Your changes collide" names the conflicting
secrets, one-time codes and recipients, and nothing is written. **Try again**
saves again and **Discard my changes** opens the store again from its file.
Unwritten changes stay on the phone until it locks.

### Removal and deletion

The trash button beside a store file in the stores list asks how to remove it:

- **Remove from pasejo** forgets the store file and gives up the app's access to
  it. The file stays where it is.
- **Delete the file** asks once more ("Delete *name* for good?"), then deletes
  the file where it is stored, also for your computers and other devices that
  use it. When the app that holds the file refuses the deletion, the store stays
  in the list.

A store in a git repository offers only **Remove from pasejo**, which removes the
store and its deploy key from the phone and leaves the repository as it is.
Remove the deploy key from the repository as well. A commit the phone has not
pushed yet is lost. Either way, changes that were not written are lost.

### Recipients

The **Recipients** button in the top bar of a store file's entries lists its
recipients with a shortened key and **Copy**. The phone's own recipient is
marked "This phone", and a recipient the phone cannot encrypt to is marked "This
phone cannot encrypt to this recipient".

In a store the phone can write, **Add recipient** takes a name and a public key:
a post-quantum age key (`age1pq1…`), a classic age key (`age1…`), an SSH key
(`ssh-ed25519`, `ssh-rsa`), an age-plugin-yubikey recipient (`age1yubikey1…`)
or a tagged hardware recipient (`age1tag1…`, `age1tagpq1…`). The app refuses
keys it cannot encrypt to, such as the recipients of other age plugins, so
adding a recipient never makes the store read-only. A post-quantum key next to
classic ones counts among them, and so does a classic key next to post-quantum
ones, since age encrypts a file to one kind only. It also refuses a key that is
listed already.
The trash button removes any recipient except the phone's own, since the phone
has to read what it saves. Later saves are no longer encrypted to a removed
recipient, while copies and earlier versions of the file, such as backups or git
history, stay readable with its key. Each addition and removal is saved to the
file like any other change.

"On a computer", below the list, holds the command that adds the store to the
pasejo CLI once the file is copied to the computer. Replace the file name with
the file's path there:

```shell
pasejo store add --path <file name> --name <store name>
```

The computer can read the store once its public key is among the recipients.

### This phone screen

"This phone" opens from the smartphone button in the top bar of the stores
screen. It shows:

- the recipient of the phone's [store-file key](_index.md#store-file-key),
  which lets computers add the phone to a store and changes at each replacement
  of that key: `age1pq1…`, or the classic `age1…` on a phone set up before
  post-quantum keys until they [move](_index.md#move-to-post-quantum-keys), with
  a short fingerprint to compare, the full key behind **Show full key**, and
  **Copy**, **Share** and **Show QR**;
- **Replace key** on that key card, which asks "Replace this phone's key?":
  "pasejo makes a new key, adds it to every store file, checks that it opens
  each of them, then removes the old key from them and deletes it. Stores that
  cannot change now finish at a later unlock." Confirming shows "Replacing this
  phone's key…" and asks for an authentication, which starts the replacement and
  opens the stores first when they are locked. The app also replaces the key on
  its own once a year;
- the phone's name among a store's recipients, which is its model name;
- whether pasejo is the phone's autofill service, and for Chrome whether it
  hands its forms to that service, with buttons to the settings that change
  either (see [Autofill status](autofill.md#autofill-status));
- the command that adds the phone to a store on a computer, with **Copy**;
- under "Repositories", each store in a git repository with the short
  fingerprint of its deploy key; tapping one opens its [Sync screen](#git-sync).

A phone without keys says so; the app creates them when you add or create a
store file or connect to a server.

"This phone", below the key card, and the stores screen say how far the last
replacement got: "This phone's key is being replaced. These stores finish at a
later unlock: *stores*" while store files wait, "This phone has a new key for
its store files. Computers that add this phone to a store need the new key."
once it finished, or what went wrong. A lock clears the notice.

### Read-only store files

A store file that lists a recipient the phone cannot encrypt to opens read-only:
"This phone cannot write this store: it lists the recipient *key*, which this
phone cannot encrypt to." Such recipients are those of age plugins other than
age-plugin-yubikey, SSH key types age does not encrypt to, and keys that do not
parse. A store that lists post-quantum and classic recipients side by side opens
read-only as well, naming a recipient of the kind other than the phone's own.
The phone reveals and copies secrets and shows time-based codes there, but
offers no edits, no recipient changes and no HOTP codes, and the
[save screen](autofill.md#saving-logins) leaves the store out. Remove the
recipient on a computer to make the store writable on the phone again.

### Store files locked by policy

While the phone is signed in to an organization whose
[`file_stores_allowed`](../../organizations/policies.md#policy-keys) policy is
`false`, the app locks the store files that are open and refuses to open,
create or save store files. The store files stay in the stores list, each with
the line "The policy file_stores_allowed forbids this." The organization's
`export_allowed` holds for store files the same way and stops their
[export for Google Password Manager](../../migrations/migrate-from-google-password-manager.md).

## Git sync

A store in a git repository syncs on its own: every save commits and pushes, and
a background job pushes what waits and fetches the branch while the app is
closed. The Sync screen shows where each such store stands and syncs it on
demand.

### Sync screen

"Sync *store*" opens from the **Sync** button in the top bar of the store's
entries, from the store's row under "Repositories" on the
[This phone screen](#this-phone-screen), and from the stores list for a store in
a git repository that did not open. It shows:

- the repository's address, branch and file path;
- "Last synced *time*", or "Not synced yet";
- "Saved on this phone. It goes to the repository once the phone reaches it."
  while a commit waits to be pushed;
- **Sync now**;
- the deploy key, "Lets this phone sync *store* with its repository", with its
  short fingerprint, the full key behind **Show full key**, and **Copy**,
  **Share** and **Show QR**;
- under "Server key", the SHA256 fingerprint of the SSH host key you confirmed,
  with "Confirmed *time*".

**Sync now** fetches the branch, merges it with the phone's changes after an
authentication, and pushes. It works while the store is open and no changed
host key stops the sync. When the same entries changed on both sides, nothing
is pushed and the store opens with the conflicting entries named, as for a
[store file](#secrets-in-store-files). When another device pushed between the
fetch and the merge, the screen says "Another device changed the store while it
synced. Your changes stay on this phone; sync again to merge them."

### Commits waiting to push

A save that cannot reach the repository stays on the phone as a commit. The
stores list marks the store "Waiting to push", and the Sync screen says the save
goes to the repository once the phone reaches it. The app pushes it as soon as
the phone has a network, and **Sync now** pushes it as well.
An HOTP code from that store shows only once the push of its advanced counter
was accepted (see [One-time codes](#one-time-codes)). Removing the store from
pasejo loses a commit that was not pushed.

### Background sync

While at least one store lives in a git repository, Android's WorkManager runs a
sync every 15 minutes whenever the phone has a network, and once more soon after
a save that waits. The job needs no authentication, because the deploy keys need
none:

- For an open store, it saves the phone's changes when the file did not move
  on, pushes, and fetches the branch.
- For a store that is not open, it pushes the commit an earlier save left.
- A merge with changes from another device needs the phone's key, so it waits
  for the next save, **Sync now** or unlock.
- A store whose host presented another key is skipped.

When a host cannot be reached, the job runs again later, waiting longer each
time. Other failures show at the store's next sync in the app.

### Changed host keys

The app connects only to the SSH host key you confirmed during the set-up. When
the host presents another key, every sync of that store stops, including the
background sync. The stores list marks the store "Server key changed, sync
stopped", an unlock that fails on it opens the Sync screen, and the Sync screen
says "The git host presented another key than the one you confirmed. Syncing
stops until you compare the new key and confirm it." with the fingerprint under
"Key the host presented".

Compare that fingerprint with the one your git host publishes for its SSH
server. Only when they match, tap **Confirm the new key** and confirm the dialog
"Confirm only if *fingerprint* is the fingerprint your git host publishes." The
app then fetches the branch with the new key and pins it, with the current time
as "Confirmed *time*". When the host presents yet another key by then, nothing is pinned and the
screen shows that key's fingerprint instead.

## One-time codes

The app shows time-based (TOTP) codes in every store and counter-based (HOTP)
codes only in store files the phone can write.

| Kind | Where | How |
|---|---|---|
| TOTP | Server stores and store files | **Show code** shows the code in groups of three with the seconds it stays valid, and fetches the next one when it expires while the entry is open. **Copy code** copies it, cleared from the clipboard like a password. |
| HOTP | Store files the phone can write | **Next code** advances the counter and saves the file. The code shows only once the file holds the advanced counter, so no code is handed out twice. HOTP codes have no copy button. |
| HOTP | Server stores and read-only store files | No code: "Only time-based codes can be shown on this phone." |

For a store in a git repository, an HOTP code waits until the push of the
advanced counter: "This code shows once its advanced counter is saved. The save
is waiting; ask again once it is written." When a merge brought in a higher
counter from another device, the app shows no code and asks you to request the
next one.

## Forget server

**Forget server** signs out of the server and forgets the phone's device there.
The device keys and the store files stay, and "On your organization's server"
returns to the [Add store sheet](#add-store-sheet). The app offers it beside the
store files when the phone's join of the organization failed, for example for a
mistyped organization identifier, or when the saved server device can no longer
be opened. It asks for confirmation first ("Forget this server?").

## Remove this device

**Remove this device** resets the app. It appears on the sign-in screen, on the
"Locked" screens and on error screens, and asks for confirmation first. It:

- deletes the device keys, the store-file keys and the sign-in, so signing in again creates a new
  device that an admin has to approve;
- forgets the store files you added, including stores in git repositories with
  their local copies and deploy keys;
- leaves the files themselves and the repositories on their hosts as they are.

Afterwards the phone can no longer open its store files, and a store file whose
only recipient is the phone can no longer be opened at all. Add another device
as a [recipient](#recipients) first to keep such a store.
