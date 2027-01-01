# SPDX-FileCopyrightText: The pasejo Authors
# SPDX-License-Identifier: 0BSD

# Statements a page must keep because leaving them out misleads an operator
# about a security boundary. Each check names the page, a fixed string the
# page has to contain, and why. A rewrite that drops one fails here, so the
# statement is either kept or replaced on purpose together with this list.

status=0

require() {
  local page="$1" text="$2" why="$3"
  if ! grep -qF -- "${text}" "${page}"; then
    echo "${page}: missing \"${text}\" (${why})" >&2
    status=1
  fi
}

page=content/integrations/external-secrets.md
require "${page}" "a credential is an audit label, not an access boundary" \
  "the bridge serves every store its device is granted to every credential"
require "${page}" "one bridge per team" \
  "separate teams need separate bridges with their own machine identity"
require "${page}" "kind: NetworkPolicy" \
  "the bridge listens on plaintext HTTP and has to be reachable only by ESO"

page=content/organizations/accounts.md
require "${page}" "The server accepts classic passkeys unless the account refuses them" \
  "a classic passkey keeps signing in until the person refuses or removes it"
require "${page}" "the passkey stays in your password manager, phone or security key" \
  "removing a passkey on the account page deletes only the server's record"

exit "${status}"
