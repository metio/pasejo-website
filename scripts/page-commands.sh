# SPDX-FileCopyrightText: The pasejo Authors
# SPDX-License-Identifier: 0BSD

# Commands that pages show in shell code blocks have to run as written in a
# POSIX shell, on macOS as well as on Linux, and for a reader who already has
# a store registered from an earlier page.

status=0

fail() {
  echo "$1" >&2
  status=1
}

# Prints "file:line:command" for every line inside a shell, sh or console
# code block of the given pages.
shell_lines() {
  awk '
    FNR == 1 { inside = 0 }
    /^[[:space:]]*```/ {
      if (inside) { inside = 0 } else if ($0 ~ /```(shell|sh|console)[[:space:]]*$/) { inside = 1 }
      next
    }
    inside { sub(/^[[:space:]]+/, ""); sub(/^\$ /, ""); print FILENAME ":" FNR ":" $0 }
  ' "$@"
}

pages=$(find content -name '*.md' -not -path 'content/commands/*' | sort)

# A pasejo argument holding &, ;, ? or * has to be quoted: unquoted, the shell
# ends the command at & or ;, and expands ? and * as a glob.
while IFS= read -r hit; do
  command="${hit#*:*:}"
  case "${command}" in pasejo\ *) ;; *) continue ;; esac
  unquoted=$(printf '%s' "${command}" | sed -e "s/'[^']*'//g" -e 's/"[^"]*"//g')
  case "${unquoted}" in
    *'&'* | *';'* | *'?'* | *'*'*) fail "${hit%"${command}"}unquoted shell metacharacter in: ${command}" ;;
  esac
done <<< "$(shell_lines ${pages})"

# Long options that only GNU coreutils knows fail on macOS and busybox.
while IFS= read -r hit; do
  command="${hit#*:*:}"
  case "${command}" in
    *'mkdir --parents'* | *'sed -i '* | *'readlink -f'* | *'base64 -w'* | *'stat -c'*)
      fail "${hit}: GNU-only option, use the POSIX form" ;;
  esac
done <<< "$(shell_lines ${pages})"

# The Git store is not the default store of a reader who registered one
# before, so every command that should act on it names it.
page=content/clients/cli/how-to-use-pasejo-with-git.md
while IFS= read -r hit; do
  command="${hit#*:*:}"
  case "${command}" in
    'pasejo hook set'* | 'pasejo secret '*)
      case "${command}" in
        *'--store my-git-store'*) ;;
        *) fail "${hit}: does not select the Git store with --store my-git-store" ;;
      esac ;;
  esac
done <<< "$(shell_lines "${page}")"

exit "${status}"
