---
title: "varlock plugin"
description: "Load the variables a .env.schema declares from pasejo stores through varlock."
weight: 2
---

[varlock](https://varlock.dev/) loads environment variables from the items a `.env.schema` declares, and its plugins add functions that read values from other sources. The plugin [varlock-plugin-pasejo](https://github.com/metio/varlock-plugin-pasejo) reads them from pasejo stores through [`pasejo secret resolve`](../commands/pasejo-cmd-secret.md). It needs pasejo 2026.11.19 or later, the first release with `pasejo secret resolve`, and varlock 1.26 or later.

## Installation

The plugin is not published to npm yet, so varlock loads it from a checkout. Clone the repository and compile `src/plugin.cts` to `dist/plugin.cjs`, either with `breto run build` or with npm:

```sh
git clone https://github.com/metio/varlock-plugin-pasejo
cd varlock-plugin-pasejo
npm ci
npm run build
```

Register the checkout's directory in the `.env.schema`; varlock loads `dist/plugin.cjs` through the `./plugin` export of its `package.json`:

```env-spec
# @plugin(/path/to/varlock-plugin-pasejo)
```

The package name is `varlock-plugin-pasejo`, which `# @plugin(varlock-plugin-pasejo)` refers to once it can be installed from npm.

## Configuration

```env-spec
# @plugin(/path/to/varlock-plugin-pasejo)
# @initPasejo(store=work)
# ---

# The first line of the secret, the password by pasejo's convention.
GITHUB_TOKEN=pasejo("api/github.com/token")

# The value of the `username: ...` line.
DB_USER=pasejo("db/prod", field=username)

# The second line, and the last line.
DB_HOST=pasejo("db/prod", line=2)
DB_NOTE=pasejo("db/prod", line=-1)

# Another store than the one @initPasejo names.
STRIPE_KEY=pasejo("stripe/live", store=personal)

# Without an entry, the item key is the entry: reads the secret DEPLOY_KEY.
DEPLOY_KEY=pasejo()
```

```sh
varlock run -- ./deploy.sh
```

### @initPasejo

The root decorator `@initPasejo` creates an instance of the plugin, which `pasejo()` and `pasejoBulk()` read through. Its options are all optional and must be static values:

- `store`: the store a reference reads when it names none. Without it, pasejo's default store applies.
- `bin`: the pasejo executable. Without it, the plugin runs `pasejo` from `PATH`.
- `offline`: `true` skips the stores' pull hooks.
- `id`: the instance's name, for several instances with different options. A function reads through a named instance when the id is its first argument.

```env-spec
# @initPasejo(store=work)
# @initPasejo(id=ci, bin=/opt/pasejo/bin/pasejo, offline=true)
# ---
TOKEN=pasejo("api/token")
CI_TOKEN=pasejo(ci, "api/token")
```

pasejo runs with varlock's environment, so `PASEJO_CONFIG` and `PASEJO_DEFAULT_STORE` apply as usual.

### pasejo()

`pasejo(entry, store=, line=, field=)` returns the value one reference selects:

- `entry`: the path of the secret. Without it, the entry is the item key, so `DEPLOY_KEY=pasejo()` reads the secret `DEPLOY_KEY`.
- `store`: the store to read, in place of the instance's store.
- `line`: the line to return, counted from 1; negative lines count from the end, so `line=-1` is the last line. Without `line` and `field`, the first line.
- `field`: the value of the line `FIELD: value`. A reference names `line` or `field`, not both.

Items using `pasejo()` are sensitive unless they say otherwise, so varlock redacts their values.

### pasejoBulk()

`pasejoBulk(prefix, store=)` reads the secrets directly below `prefix`, as `pasejo secret list` names them, and returns a JSON object of their first lines keyed by the last segment of each path. With `@setValuesBulk`, it sets the items of those names:

```env-spec
# @plugin(/path/to/varlock-plugin-pasejo)
# @initPasejo()
# @setValuesBulk(pasejoBulk("app/prod"))
# ---

# Set from app/prod/DATABASE_URL and app/prod/STRIPE_KEY.
DATABASE_URL=
STRIPE_KEY=
```

Secrets further down, such as `app/prod/aws/KEY`, are left out. Without a prefix, `pasejoBulk()` reads the secrets at the top of the store.

## Behavior

varlock resolves items in parallel. The plugin collects the references of a load and passes them to a single `pasejo secret resolve` per instance, which decrypts each store it names once. A YubiKey therefore asks for one touch per store and load, where ``exec(`pasejo secret show ...`)`` in every item asks once per variable. The plugin waits until no new reference arrived for 25 ms, at most 250 ms after the first one; a reference whose entry depends on another `pasejo()` value is read after that value, in a second call. Each reference is read once per load, however many items use it.

`pasejoBulk()` lists the store with `pasejo secret list` before it reads the values, so it decrypts that store once more. `@setValuesBulk` runs before varlock resolves the items, so its values and the items' references are read in separate calls.

pasejo resolves the references of a call together: one missing secret, line or field, or a store that does not exist, fails every value of that call. The error names the items of the call, and pasejo's own message on stderr says which reference failed.

## Hardware keys and passphrases

pasejo's stderr goes to varlock's stderr, and nothing pasejo prints appears in an error of the plugin. When varlock runs in a terminal, pasejo asks for YubiKey PINs, touch confirmations and identity passphrases there. When stderr is not a terminal, as in an editor or a CI job, pasejo asks through pinentry: the program named by `PINENTRY_PROGRAM`, else `pinentry` from `PATH`. [Use YubiKeys](../clients/cli/how-to-use-yubikeys.md#programs-that-run-pasejo) describes what happens without one.
