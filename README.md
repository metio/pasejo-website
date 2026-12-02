<!--
SPDX-FileCopyrightText: The pasejo-website Authors
SPDX-License-Identifier: 0BSD
-->

# pasejo-website

The sources of [pasejo.org](https://pasejo.org/), the website of
[pasejo](https://github.com/metio/pasejo): a Hugo site on the
[metio theme](https://github.com/metio/metio-hugo-theme), deployed to the
Cloudflare Pages project `pasejo` from `main`.

## Building

The tools come from [breto](https://github.com/metio/breto); run
`eval "$(breto env)"` in the checkout, after
`git submodule update --init` for the theme.

| Command | What it does |
| --- | --- |
| `breto run commands` | Writes the command pages of the pinned pasejo release into `content/commands/`. |
| `breto run website` | Builds the site into `public/`, command pages included. |
| `breto run serve` | Serves the site with live reload on <http://localhost:1212>. |
| `htmltest` | Checks the built site for dead links and missing alt text. |
| `breto run ci-lint` | The lints CI runs. |

The command pages come from `docs/commands/` of the pasejo release named in
`scripts/pasejo-docs.sh`, where pasejo's tests run every command they show.
Edit them there. `scripts/icons.sh` renders the favicons and the link-preview
card from `static/images/logo.svg` and needs ImageMagick.

## License

[0BSD](LICENSES/0BSD.txt).
