---
title: "Run commands with secrets"
description: "Start a program with values from secrets in its environment, and keep those values out of its output."
weight: 21
---

`pasejo exec` starts another program with values from secrets added to its environment, so a token or password never has to be written into a file, a shell variable or the shell history. `--env` sets a variable to the first line of a secret, where pasejo keeps the password, and `--env-field` sets it to the value of one `field: value` line:

```shell
pasejo exec --env GITHUB_TOKEN=api/github.com/token --env-field DB_USER=db/prod=username -- ./deploy.sh
```

Both flags repeat, and every value comes from the store `--store` selects. pasejo decrypts the store once before the program starts and runs pull hooks as for any other read. When a secret, line or field is missing, pasejo names the variable and does not start the program. The values stay in the program's environment while it runs, so every process it starts inherits them, and on Linux other processes of the same user can read them from `/proc/<pid>/environ`.

## Values in the program's output

When the output of `pasejo exec` goes to a file, a pipe or a CI log, pasejo replaces each value in the program's stdout and stderr with `${VARIABLE}`, so a program that prints its configuration does not leave the token in the log:

```shell
pasejo exec --env API_TOKEN=api/example/token -- ./script.sh > run.log
```

When stdout is a terminal, the output passes through unchanged and the program keeps the terminal for itself, which editors and other interactive programs need. Two flags override this:

- `--redact` replaces the values when stdout is a terminal as well, for example while sharing a screen.
- `--no-redact` passes the output through unchanged when stdout is not a terminal. A script that reads a value from the captured output of `pasejo exec` needs it, because the output otherwise holds `${VARIABLE}` instead of the value:

```shell
pasejo exec --no-redact --env TOKEN=api/token -- sh -c 'printf %s "$TOKEN"' > token
```

Only stdout decides. With stdout on a terminal and only stderr redirected, as in `2> errors.log`, the output passes through unchanged and the file can hold values, so add `--redact` there.

While redacting, pasejo runs the program as a child and exits with its exit code, or with 128 plus the signal number when a signal ended it. Values shorter than 3 characters are not replaced, and pasejo warns about them. The replacement matches the exact bytes of each value, so a value the program prints in another form, such as base64, URL-encoded or split across lines, passes through unchanged. Redaction keeps values out of logs by accident; it does not stop a program that sets out to reveal them.

## Related commands

The [exec command reference](../../commands/pasejo-cmd-exec.md) lists every option. [`pasejo secret resolve`](../../commands/pasejo-cmd-secret.md) offers the same lookup to other programs: it reads references as JSON on stdin and prints the values as JSON, which is how the [fnox plugin](../../integrations/fnox-plugin.md) and the [varlock plugin](../../integrations/varlock-plugin.md) read secrets.

[breto](../../integrations/breto.md) runs `pasejo secret show` for each variable of a project that names a secret, and only for the commands `breto run` starts.
