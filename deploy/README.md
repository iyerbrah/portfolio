# ramiyer.tech's server

The portfolio is a static site served by nginx on the Hostinger VPS that also runs Jhola, QuoteRunner and Plainsight. There is no app process: nginx serves the files in `/var/www/ramiyer.tech/current`.

| What | Where |
| --- | --- |
| Live site | https://ramiyer.tech (www redirects to it) |
| Server | the shared Hostinger VPS (`ram@jhola.ramiyer.tech`) |
| DNS | Hostinger DNS: `A @` → the VPS (`189.72.147.30`, the same as `jhola`); `www` is a CNAME to `ramiyer.tech.` |
| Files | `/var/www/ramiyer.tech/releases/<commit>/`; `current` is a symlink to the live one |
| nginx | `/etc/nginx/sites-available/ramiyer.tech`, from [nginx/ramiyer.tech.conf](nginx/ramiyer.tech.conf) plus certbot's HTTPS lines |
| Certificate | Let's Encrypt, for `ramiyer.tech` and `www.ramiyer.tech`, renews itself |
| Deploys | GitHub Actions ([.github/workflows/deploy.yml](../.github/workflows/deploy.yml)) on every push to `main`, after the link check passes |
| Deploy user | `portfolio-deploy`: no password; its one SSH key can only run `/usr/local/sbin/portfolio-deploy` |
| Deploy state | `/var/lib/portfolio-deploy`: a clone of the repo, `current` and `history` |

## Ship a change
Push or merge to `main`. The workflow checks every link and file, then the server copies `site/` into a new release folder and switches `current` to it in one rename. There is no downtime.

**Roll back:** Actions → Deploy → Run workflow, then paste an older commit SHA. Or on the server: `sudo /usr/local/sbin/portfolio-deploy <sha>`. The last 5 releases stay on disk.

## One-time setup
Commands run on the server unless they say "on your Mac". Do them in this order. nginx must know the site before DNS points at the server; otherwise ramiyer.tech would show whichever app is nginx's default.

### 1. nginx site (on your Mac, then on the server)
```bash
scp deploy/nginx/ramiyer.tech.conf deploy/server/portfolio-deploy deploy/server/setup-github-deploy.sh ram@jhola.ramiyer.tech:
```

```bash
sudo install -d -m 755 /var/www/ramiyer.tech/releases
sudo cp ~/ramiyer.tech.conf /etc/nginx/sites-available/ramiyer.tech
sudo ln -s /etc/nginx/sites-available/ramiyer.tech /etc/nginx/sites-enabled/ramiyer.tech
sudo nginx -t && sudo systemctl reload nginx
```
`nginx -t` must pass before the reload. nginx is shared with the other three sites.

### 2. Deploy key (on your Mac)
```bash
ssh-keygen -t ed25519 -N "" -C "github-actions portfolio deploy" -f ~/.ssh/portfolio_deploy
```

```bash
scp ~/.ssh/portfolio_deploy.pub ram@jhola.ramiyer.tech:
```

On the server:
```bash
sudo bash setup-github-deploy.sh portfolio_deploy.pub
```

On your Mac, give GitHub the private key and the pinned host key:
```bash
gh secret set DEPLOY_SSH_KEY --repo iyerbrah/portfolio < ~/.ssh/portfolio_deploy
```

```bash
ssh-keyscan -t ed25519 jhola.ramiyer.tech | gh variable set DEPLOY_KNOWN_HOSTS --repo iyerbrah/portfolio
```

### 3. First deploy
Run **Actions → Deploy → Run workflow** (an empty SHA means latest `main`). Then check on the server that nginx serves the page for the name:
```bash
curl -s -H "Host: ramiyer.tech" http://127.0.0.1/ | grep -o "<title>.*</title>"
```

### 4. DNS
In Hostinger DNS, change the `@` A record from the parking IP (`2.57.91.91`) to the VPS (`189.72.147.30`, the same as `jhola`), with TTL 300. `www` is already a CNAME to `ramiyer.tech.` and follows on its own. The zone has no MX or TXT records. Wait until it resolves:
```bash
dig +short ramiyer.tech www.ramiyer.tech
```

### 5. HTTPS
```bash
sudo certbot --nginx -d ramiyer.tech -d www.ramiyer.tech --redirect
```

### 6. Check
```bash
curl -sI https://ramiyer.tech | head -1
```

```bash
curl -sI http://ramiyer.tech | grep -i location
```

```bash
curl -sI https://www.ramiyer.tech | grep -i location
```

The first should print `HTTP/2 200`. The second and third should point at `https://ramiyer.tech/`.
