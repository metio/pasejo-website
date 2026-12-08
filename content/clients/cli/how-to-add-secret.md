---
title: "Add secrets"
description: "Add single-line and multi-line secrets, read them from stdin or generate them, and edit them in your editor."
weight: 7
aliases:
  - /guides/how-to-add-secret/
---

Secrets are part of a store and shared with all users of the store. They can be arbitrary long text in any format and typically contain the 'secret' or 'password' in their first line. You can add a secret to a specific store using the [pasejo secret add](../../commands/pasejo-cmd-secret.md) command.

## Add a single-line secret

You can add a single-line secret to your store like this:

```shell
pasejo secret add some-secret
```

`pasejo` will prompt you to enter the secret, and it will be stored in the store with the name `some-secret`.

## Add a multi-line secret

You can add a multi-line secret to your store like this:

```shell
pasejo secret add some-secret --multiline
```

`pasejo` will open your configured editor, and you can enter the secret in the editor. When you save and close the editor, the secret will be stored in the store with the name `some-secret`. [Edit a secret](#edit-a-secret) describes how pasejo chooses the editor and what it does with the result.

## Edit a secret

`pasejo secret edit` opens an existing secret in the same editor, and `secret add --multiline` uses it for a new one:

```shell
pasejo secret edit some-secret
```

### Choosing the editor

pasejo starts `$VISUAL`, else `$EDITOR`, else `nano` (`notepad` on Windows). A variable that is blank counts as unset. The value is read the way git reads it: a value without shell metacharacters names the program, and any other value is a command line that `/bin/sh` runs with the file name appended as a separate argument, so `EDITOR="code --wait"` and `EDITOR="emacsclient -t"` work. A value that names an existing file runs as that program even when its path contains spaces, and a relative program path such as `./bin/editor` is resolved against the directory pasejo was started in. Windows has no `/bin/sh`, so the value is split on whitespace there, and double quotes group a path that contains spaces:

```text
"C:\Program Files\Notepad++\notepad++.exe" -multiInst
```

An editor that opens a window and returns at once needs its wait flag, such as `code --wait`, `subl -w` or `gvim -f`. Without it the editor returns before anything is saved, and pasejo reports the secret as unchanged.

### What happens to the result

The edited text is stored when the editor exits with status 0. Trailing line breaks are removed, and CRLF line endings the editor wrote become LF when the secret had none. The secret stays as it was in these cases:

- The editor exits with a non-zero status or ends by a signal, for example `:cq` in vim.
- The editor removes the file or replaces it with a symlink or a directory.
- The text is not valid UTF-8.
- The text is empty. `pasejo secret remove` removes a secret.

When the editor saves the secret exactly as it was, pasejo says so and neither rewrites the store nor runs push hooks.

Ctrl-C, `SIGTERM` and `SIGHUP` that arrive while the editor is open do not end pasejo. They leave the secret unchanged after the editor exits.

### The temporary file

Each edit gets a fresh directory with mode `0700` that holds one file with mode `0600`. pasejo creates the directory in `$XDG_RUNTIME_DIR` when that is set to an absolute path, else in `/dev/shm`; both are RAM-backed on most Linux systems. When neither accepts the directory, as on macOS and Windows, pasejo prints a warning and uses the system temporary directory, which may be stored on disk.

The editor starts in that directory, so it works even when the directory pasejo was started in has been deleted, and it finds no project-local editor configuration there. After the editor exits, pasejo overwrites every file in the directory with zeros and removes it, including swap and backup files the editor left next to the secret. On Unix it also overwrites the original file when the editor saved by writing a new file and renaming it over the old one.

Some exposures remain. `SIGKILL`, a power loss or a crash while the editor is open skips the cleanup. Editors may write swap, backup or undo files outside the directory, as Neovim does under `~/.local/state/nvim`. On Windows the original file is not overwritten after a rename save.

## Add a secret from stdin

You can also add a secret from stdin like this:

```shell
echo "my secret" | pasejo secret add some-secret
```

This will read the secret from stdin and store it in the store with the name `some-secret`.

## Generate a secret

You can also generate a secret with `secret generate`. For example, to generate a random password, you can run:

```shell
pasejo secret generate --length 42 some-secret
```

This will generate a random password with a length of 42 characters and store it in the store with the name `some-secret`.

Generated passwords contain numbers, lowercase letters and uppercase letters by default, exclude similar-looking characters (`` iI1loO0"'`| ``), and are strict, meaning every enabled kind of character must appear at least once. Symbols (`--symbols`) and spaces (`--spaces`) are off by default. Each of the defaults can be turned off with its negation flag: `--no-numbers`, `--no-lowercase-letters`, `--no-uppercase-letters`, `--no-exclude-similar-characters` and `--no-strict`. When a flag and its negation both appear, the last one on the command line wins. For example, a 6-character PIN made of digits only:

```shell
pasejo secret generate --length 6 --no-lowercase-letters --no-uppercase-letters some-pin
```

To use the generated password right away, `--clip` (`-c`) copies it to the clipboard once the store is written, with the same timeout and notification as `secret show --clip`:

```shell
pasejo secret generate --length 42 --clip some-secret
```

`--clip` also works with `--inplace`, which overwrites only the password of an existing secret. For a remote store, the organization's policy must allow copies, and its `clipboard_clear_seconds` caps the timeout.
