# SPDX-FileCopyrightText: The pasejo Authors
# SPDX-License-Identifier: 0BSD

# Renders the favicons and the link-preview card from static/images/logo.svg.
# The PNG and ICO files are committed, so only a change to the mark needs this.
# It needs ImageMagick 7 with the librsvg delegate, which the project's breto
# toolchain does not carry; run it where `magick` is installed.

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${repo_root}"

logo="static/images/logo.svg"
jost="themes/metio/assets/pages/fonts/jost-300.woff2"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

cp "${logo}" static/favicon.svg
magick -background none -density 384 "${logo}" -resize 180x180 -strip static/apple-touch-icon.png
for size in 16 32 48; do
  magick -background none -density 384 "${logo}" -resize "${size}x${size}" -strip "${work}/icon-${size}.png"
done
magick "${work}/icon-48.png" "${work}/icon-32.png" "${work}/icon-16.png" static/favicon.ico

# 1200x630 card: the mark beside the wordmark on the mark's navy field, in Jost
# Light and the peach of the mark's linework.
magick -background none -density 768 "${logo}" -resize 300x300 "${work}/mark.png"
magick -size 1200x630 xc:'#002050' \
  "${work}/mark.png" -geometry +190+165 -composite \
  -font "${jost}" -pointsize 150 -fill '#f6c1ae' -annotate +540+370 'pasejo' \
  -strip static/og-image.png
