#!/bin/bash
# One-time server setup for ramiyer.tech, run from this folder on your Mac:
#   scripts/server-setup.sh
# It copies the nginx site and deploy scripts to the VPS, then (asking for your SSH key's
# passphrase and your server sudo password) installs the nginx site, creates /var/www/ramiyer.tech
# and the portfolio-deploy user with GitHub's deploy key. Safe to run again.
# By IP, because the ramiyer.tech names point at Cloudflare's proxy, which doesn't pass SSH.
set -euo pipefail
cd "$(dirname "$0")/.."
HOST=${1:-ram@189.72.147.30}
PUB=~/.ssh/portfolio_deploy.pub
[[ -f $PUB ]] || { echo "Missing $PUB" >&2; exit 1; }

echo "→ Copying files to $HOST"
scp deploy/nginx/ramiyer.tech.conf deploy/server/portfolio-deploy deploy/server/setup-github-deploy.sh "$PUB" "$HOST:"

echo "→ Installing on the server (sudo asks for your server password)"
ssh -t "$HOST" 'set -e
  sudo install -d -m 755 /var/www/ramiyer.tech/releases
  if [ ! -e /etc/nginx/sites-available/ramiyer.tech ]; then
    sudo cp ~/ramiyer.tech.conf /etc/nginx/sites-available/ramiyer.tech
  else
    echo "  nginx site already there; left as is (certbot may have edited it)"
  fi
  sudo ln -sf /etc/nginx/sites-available/ramiyer.tech /etc/nginx/sites-enabled/ramiyer.tech
  sudo nginx -t
  sudo systemctl reload nginx
  sudo bash ~/setup-github-deploy.sh ~/portfolio_deploy.pub
  echo "✓ Server ready"'
