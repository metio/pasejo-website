# SPDX-FileCopyrightText: The pasejo Authors
# SPDX-License-Identifier: 0BSD

# Live-reloading server on http://localhost:1212.
#
# The resource and publish directories sit outside the repository. Hugo
# fingerprints the CSS with a subresource-integrity hash keyed to the baseURL
# and caches it in resources/_gen; sharing that cache with a production build
# would serve CSS whose hash the browser rejects, and the page would render
# unstyled.

if [ ! -f content/commands/_index.md ]; then
  bash -euo pipefail scripts/pasejo-docs.sh
fi
env HUGO_RESOURCEDIR=/tmp/hugo-resources-pasejo HUGO_PUBLISHDIR=/tmp/hugo-public-pasejo \
  hugo server --port 1212 --minify --printI18nWarnings --printPathWarnings --printUnusedTemplates
