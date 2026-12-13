# ramiyer.tech

My portfolio: one hand-written HTML page, with no framework, no build step and no analytics. It links to my three live AI agents and their public eval pages.

- `site/`: everything that is served (`index.html`, screenshots, `og.png` link preview, `resume.pdf`, `404.html`).
- `og/`: the HTML the link-preview image and the touch icon are rendered from.
- `scripts/check-links.sh`: checks that every link and image on the page answers. CI runs it before each deploy.
- `deploy/`: the nginx site, the deploy script and the one-time server setup ([deploy/README.md](deploy/README.md)).

## Work on it locally
```bash
python3 -m http.server 8090 -d site
```

## Re-render the link preview after changing the headline or numbers
```bash
CH=$(ls ~/Library/Caches/ms-playwright/chromium_headless_shell-*/*/chrome-headless-shell | head -1)
"$CH" --headless --hide-scrollbars --window-size=1200,630 --virtual-time-budget=6000 --screenshot=site/og.png "file://$PWD/og/og.html"
```

## Rule for numbers
Every number on the page must match the app's live eval page on the day it ships, and must name its run, date and model.
