#!/bin/bash
# One-time server setup for ramiyer.tech, for Hostinger's browser terminal (already root).
# Fetches the nginx site, deploy script and GitHub's public deploy key from this repo at a
# fixed commit, installs the nginx site and the portfolio-deploy user. Safe to run again.
set -euo pipefail
SHA=${1:?usage: root-setup.sh <commit sha>}
RAW=https://raw.githubusercontent.com/iyerbrah/portfolio/$SHA
[[ $(id -u) -eq 0 ]] || { echo "Run as root (Hostinger's browser terminal is root)." >&2; exit 1; }
TMP=$(mktemp -d)
for f in deploy/nginx/ramiyer.tech.conf deploy/server/portfolio-deploy deploy/server/setup-github-deploy.sh deploy/portfolio_deploy.pub; do
  curl -fsSL "$RAW/$f" -o "$TMP/$(basename "$f")"
done
install -d -m 755 /var/www/ramiyer.tech/releases
if [[ ! -e /etc/nginx/sites-available/ramiyer.tech ]]; then
  cp "$TMP/ramiyer.tech.conf" /etc/nginx/sites-available/ramiyer.tech
else
  echo "  nginx site already there; left as is"
fi
ln -sf /etc/nginx/sites-available/ramiyer.tech /etc/nginx/sites-enabled/ramiyer.tech
nginx -t
systemctl reload nginx
bash "$TMP/setup-github-deploy.sh" "$TMP/portfolio_deploy.pub"
rm -rf "$TMP"
echo "✓ Server ready"
