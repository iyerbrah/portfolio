# ramiyer.tech's server

The portfolio is a static site served by nginx on the Hostinger VPS that also runs Jhola, QuoteRunner and Plainsight. There is no app process: nginx serves the files in `/var/www/ramiyer.tech/current`.

| What | Where |
| --- | --- |
| Live site | https://ramiyer.tech (www redirects to it) |
| Server | the shared Hostinger VPS, `189.72.147.30`. SSH by IP (`ram@189.72.147.30`): the hostnames go through Cloudflare's proxy, which doesn't pass SSH |
| DNS | **Cloudflare** (nameservers `hans`/`magali.ns.cloudflare.com`), proxied: `A @` → `189.72.147.30`; `www` a CNAME to `ramiyer.tech`. The zone in Hostinger's hPanel is not used |
| Files | `/var/www/ramiyer.tech/releases/<commit>/`; `current` is a symlink to the live one |
| nginx | `/etc/nginx/sites-available/ramiyer.tech`, from [nginx/ramiyer.tech.conf](nginx/ramiyer.tech.conf) plus certbot's HTTPS lines |
| Certificate | Let's Encrypt, for `ramiyer.tech` and `www.ramiyer.tech`, renews itself |
| Deploys | GitHub Actions ([.github/workflows/deploy.yml](../.github/workflows/deploy.yml)) on every push to `main`, after the link check passes |
| Deploy user | `portfolio-deploy`: no password; its one SSH key (`~/.ssh/portfolio_deploy` on the Mac, secret `DEPLOY_SSH_KEY` on GitHub) can only run `/usr/local/sbin/portfolio-deploy` |
| GitHub settings | secret `DEPLOY_SSH_KEY`; variables `DEPLOY_HOST` (the IP) and `DEPLOY_KNOWN_HOSTS` (the server's pinned host key) |
| Deploy state | `/var/lib/portfolio-deploy`: a clone of the repo, `current` and `history` |

## Ship a change
Push or merge to `main`. The workflow checks every link and file, then the server copies `site/` into a new release folder and switches `current` to it in one rename. There is no downtime.

**Roll back:** Actions → Deploy → Run workflow, then paste an older commit SHA. Or on the server: `sudo /usr/local/sbin/portfolio-deploy <sha>`. The last 5 releases stay on disk.

## One-time setup
Already done from the Mac: the deploy key (`~/.ssh/portfolio_deploy`) and the GitHub secret and variables.

### 1. Server (one command on your Mac; it asks for your SSH key passphrase and your server sudo password)
```bash
scripts/server-setup.sh
```
This installs the nginx site, `/var/www/ramiyer.tech` and the `portfolio-deploy` user. nginx is shared with the other three sites, so the script runs `nginx -t` before reloading.

### 2. First deploy
Run **Actions → Deploy → Run workflow**, or push to `main`.

### 3. DNS in Cloudflare
In Cloudflare, under ramiyer.tech → DNS, edit the `ramiyer.tech` (`@`) A record so it points at `189.72.147.30`, proxied (orange cloud). Leave `www` as it is. Delete any other `@` A or AAAA records that still point at Hostinger's parking page (`2.57.91.91`).

### 4. HTTPS on the server (origin certificate for Cloudflare's Full mode)
```bash
ssh -t ram@189.72.147.30 'sudo certbot --nginx -d ramiyer.tech -d www.ramiyer.tech --redirect'
```

### 5. Check
```bash
curl -sI https://ramiyer.tech | head -1
```
It should print `HTTP/2 200`, and the page should be the portfolio, not the parking page.
