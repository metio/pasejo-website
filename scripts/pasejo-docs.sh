# SPDX-FileCopyrightText: The pasejo Authors
# SPDX-License-Identifier: 0BSD

# Writes the command pages of pasejo's main branch into content/commands/.
#
# The site documents main. The pages live in metio/pasejo under docs/commands/,
# where its trycmd suite runs every command they show against the binary, so
# their help output is main's own. We fetch them at a pinned commit of main
# instead of keeping a copy that would drift. The commit is the trust anchor:
# the fetch asks GitHub for that object and refuses anything else, so a moved
# branch changes nothing until Renovate moves the commit to main's new head.

# renovate: datasource=git-refs depName=https://github.com/metio/pasejo
pasejo_branch="main"
pasejo_commit="97e6f04bd10f544ecf2272ef390f40b2baca7f59"

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
target="${repo_root}/content/commands"

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

git -C "${work}" init --quiet
git -C "${work}" fetch --quiet --depth 1 --no-tags https://github.com/metio/pasejo.git "${pasejo_commit}"
fetched="$(git -C "${work}" rev-parse FETCH_HEAD)"
if [ "${fetched}" != "${pasejo_commit}" ]; then
  echo "fetched ${fetched}, expected ${pasejo_commit}" >&2
  exit 1
fi
mkdir "${work}/tree"
git -C "${work}" archive FETCH_HEAD docs/commands | tar -x -C "${work}/tree"

rm -rf "${target}"
mkdir -p "${target}"

# Each page opens with its title as a level-1 heading. The theme renders the
# title from the front matter, so the heading moves there. A page without one
# means the layout in pasejo changed, and the build stops rather than guess.
convert() {
  local source="$1" destination="$2" title="$3" weight="$4"
  local first
  first="$(head -n 1 "${source}")"
  case "${first}" in
    "# "*) ;;
    *)
      echo "${source#"${work}/tree/"} does not open with a level-1 heading" >&2
      exit 1
      ;;
  esac
  if [ -z "${title}" ]; then
    title="${first#"# "}"
    title="${title//\`/}"
  fi
  {
    printf -- '---\n'
    printf 'title: "%s"\n' "${title}"
    printf 'weight: %s\n' "${weight}"
    printf 'pasejoCommit: "%s"\n' "${pasejo_commit}"
    printf -- '---\n'
    printf '\n> [!NOTE]\n> This page shows the %s branch of pasejo at commit [%s](https://github.com/metio/pasejo/commit/%s). It is generated from the pasejo repository, whose tests run every command on it.\n' "${pasejo_branch}" "${pasejo_commit:0:7}" "${pasejo_commit}"
    tail -n +2 "${source}"
  } > "${destination}"
}

convert "${work}/tree/docs/commands/README.md" "${target}/_index.md" "Commands" 1
weight=1
for page in "${work}"/tree/docs/commands/pasejo-cmd-*.md; do
  weight=$((weight + 1))
  convert "${page}" "${target}/$(basename "${page}")" "" "${weight}"
done

# The pages link two how-tos at their place in pasejo's docs/guides/, and the
# site keeps them in the command line section instead.
sed -i \
  -e 's#](\.\./guides/how-to-use-pasejo-with-git\.md#](../clients/cli/how-to-use-pasejo-with-git.md#g' \
  -e 's#](\.\./guides/how-to-use-yubikeys\.md#](../clients/cli/how-to-use-yubikeys.md#g' \
  "${target}"/*.md

echo "wrote $(find "${target}" -name '*.md' | wc -l) command pages of pasejo ${pasejo_branch} at ${pasejo_commit:0:7} into content/commands"
