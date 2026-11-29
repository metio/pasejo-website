# SPDX-FileCopyrightText: The pasejo Authors
# SPDX-License-Identifier: 0BSD

# One-shot production build of the site into public/, with every Hugo warning
# surfaced. CI's docs-lint job builds the same way before htmltest runs.

bash -euo pipefail scripts/pasejo-docs.sh
hugo --minify --printI18nWarnings --printPathWarnings --printUnusedTemplates
