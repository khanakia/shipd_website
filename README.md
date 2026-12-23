# shipd.fyi

The home page of [shipd](https://shipd.fyi/): what shipd is, the apps published under shipd.fyi, how signing in with Google works, and the privacy policy and terms. The first app is Slab ([slab.shipd.fyi](https://slab.shipd.fyi/)), an online database with forms and an API. Google's review of the shipd sign-in ([id.shipd.fyi](https://id.shipd.fyi/)) reads this page too, so the name, the description of the apps and the policy links must stay on it.

![shipd.fyi home page](docs/screenshots/home.png)

It is a Hugo site (no theme, no JavaScript) deployed to GitHub Pages.

## Run it locally

Styling is Tailwind CSS v4 (utilities in the layouts; theme tokens in `@theme` in `assets/css/input.css`). The built stylesheet is committed at `static/css/main.css`, so plain `hugo server` works as-is; rebuild it after editing `assets/css/input.css` or any class in `layouts/`:

```bash
npm install        # once; also turns on the git hooks
npm run build:css  # tailwindcss -> static/css/main.css (minified)
hugo server -D
# open http://localhost:1313/
```

While editing classes, `npm run watch:css` rebuilds on change. The GitHub Pages workflow runs `npm ci && npm run build:css` before Hugo, so the committed CSS is only a local convenience.

Build the production site into `public/`:

```bash
hugo --gc --minify
```

`npm install` also turns on the git hooks in `.githooks/`. This repository is public, so they refuse a commit or push that holds a private name, an IP address, a local or server path, or a secret (gitleaks, when installed). The private names are read from `~/.config/names-guard/terms.txt` on your machine and are never stored here; without that file only the other checks run. `npm run test:hooks` tests them.

## Add an app

Slab has its own section in `layouts/index.html`. Every other app comes from `data/apps.yaml`: add one block and it appears under "More apps" (with no other app in the file, that section says more are being built).

```yaml
  - name: "Example"
    host: "example.shipd.fyi"
    description: "One plain line on what it does."
    status: "live"   # or "soon": listed without a link
```

## Change wording, brand and contact

- `hugo.yaml` `params:` holds the default description, the sign-in host and `contactEmail`, the one place for the support address used on the home, privacy and terms pages and in the footer.
- `content/privacy.md` and `content/terms.md` are the policy pages. Change the "Last updated" date with the text, and keep the privacy page in step with what the sign-in service and the apps really store.
- Colours and fonts are tokens in the `@theme` block of `assets/css/input.css`; everything else is Tailwind utilities in `layouts/`. The fonts are Latin subsets of Archivo in `static/fonts/` (SIL Open Font License, `static/fonts/OFL.txt`).
- The logo is `static/logo.svg` (header, footer, favicon). `static/logo-120.png` is the same at 120x120 for the Google consent screen; remake it with `rsvg-convert -w 120 -h 120 static/logo.svg -o static/logo-120.png`. The large boat on the home page is `layouts/partials/boat.html`, the logo's boat without its tile.
- `static/img/` holds real Slab screenshots with sample data (WebP).

## Deploy to GitHub Pages

1. The repo is [`khanakia/shipd_website`](https://github.com/khanakia/shipd_website) on GitHub.
2. Repo **Settings → Pages → Build and deployment → Source: GitHub Actions**. Pushes to `main` then deploy via `.github/workflows/hugo.yaml`.
3. **Settings → Pages → Custom domain: `shipd.fyi`**, and enable **Enforce HTTPS** once the certificate is issued.

### DNS at the apex

GitHub Pages serves the apex domain from these IPv4 addresses. In Cloudflare DNS for `shipd.fyi`, point the apex `@` (root) at all four, and add a `www` CNAME to the GitHub Pages host (`<owner>.github.io`):

```
@    A     185.199.108.153
@    A     185.199.109.153
@    A     185.199.110.153
@    A     185.199.111.153
www  CNAME <owner>.github.io
```

Notes: `*.shipd.fyi` dev-preview names and `id.shipd.fyi` are separate records/apps and are not touched by the apex records above. If the apex records are proxied (orange cloud), verify GitHub Pages still verifies and issues its certificate; DNS-only (grey cloud) on the apex records is the reliable default.

### Live state (launched 2026-12-09)

- Pages is enabled with **GitHub Actions** as the source (`gh api repos/khanakia/shipd_website/pages` → `build_type: workflow`), custom domain `shipd.fyi` is set, and the repo is **public** (required for Pages on a free plan).
- DNS is set exactly as above: four DNS-only apex `A` records (185.199.108–111.153, TTL 300) and `www CNAME khanakia.github.io` (DNS-only). The previous proxied apex record was deleted; `id`, `slab`, `slab-stag`, the `*.shipd.fyi` tunnel CNAME, MX and TXT records were not touched.
- Certificate provisioning takes minutes to up to an hour after the DNS change: until it finishes, the Pages API shows `https_enforced:false`, `html_url` stays `http://`, and the edge presents GitHub's `CN=*.github.io` certificate. Watch it in the UI at **Settings → Pages → Custom domain** (certificate state plus the greyed-out "Enforce HTTPS" checkbox), or with `gh api repos/khanakia/shipd_website/pages -q .https_enforced` and `curl -sv --resolve shipd.fyi:443:185.199.108.153 https://shipd.fyi/` (look for `subject: CN=shipd.fyi`). Enforce HTTPS flips on automatically once the certificate is issued.
- **Rollback:** remove the custom domain in Settings → Pages (or `gh api repos/khanakia/shipd_website/pages -X PUT -f cname=`), delete the four apex `A` records and the `www` CNAME, and re-add the previous proxied apex record if the old origin is wanted again (its address is in the private notes). The site keeps serving at `https://khanakia.github.io/shipd_website/` either way.

## Layout of the page

1. Header: logo and name, Sign in (jumps to the sign-in section).
2. Intro: what shipd is, Slab in one sentence, Open Slab, and the logo's boat on the waterline.
3. Slab: who it is for, then the table, a form, a board and an API call, with Open Slab again at the end.
4. More apps: the other apps of `data/apps.yaml`.
5. Sign in with Google: what Google shares, where to sign in to Slab and to shipd, and the support address.
6. Footer: privacy policy, terms of service, contact.
