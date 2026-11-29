# SPDX-FileCopyrightText: The pasejo Authors
# SPDX-License-Identifier: 0BSD

# Writes the command pages of one pasejo release into content/commands/.
#
# The pages live in metio/pasejo under docs/commands/, where its trycmd suite
# runs every command they show against the binary, so their help output is the
# release's own. We fetch them at a pinned commit instead of keeping a copy that
# would drift. The commit is the trust anchor: the fetch asks GitHub for that
# object and refuses anything else, so a moved tag changes nothing. Renovate
# bumps the version and the commit together.

# renovate: datasource=github-tags depName=metio/pasejo
pasejo_version="2026.11.26"
pasejo_commit="992a9c891e4cd86d6404ac9cd15626a706060c8b"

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
    printf 'pasejoVersion: "%s"\n' "${pasejo_version}"
    printf -- '---\n'
    printf '\n> [!NOTE]\n> This page shows pasejo %s. It is generated from the pasejo repository, whose tests run every command on it.\n' "${pasejo_version}"
    tail -n +2 "${source}"
  } > "${destination}"
}

convert "${work}/tree/docs/commands/README.md" "${target}/_index.md" "Commands" 1
weight=1
for page in "${work}"/tree/docs/commands/pasejo-cmd-*.md; do
  weight=$((weight + 1))
  convert "${page}" "${target}/$(basename "${page}")" "" "${weight}"
done

echo "wrote $(find "${target}" -name '*.md' | wc -l) command pages of pasejo ${pasejo_version} into content/commands"
