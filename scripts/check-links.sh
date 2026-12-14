#!/bin/bash
# Checks every link and image on the page answers. Local files are checked on disk;
# outside links with curl (LinkedIn refuses bots, so a 999 from it counts as fine).
#   scripts/check-links.sh            # checks site/index.html
set -uo pipefail
cd "$(dirname "$0")/../site"
fail=0
for url in $(cat index.html agents.html | grep -oE '(href|src)="[^"#]+"' | sed -E 's/^(href|src)="//; s/"$//' | sort -u); do
  case "$url" in
    mailto:*|https://fonts.googleapis.com|https://fonts.gstatic.com) continue ;;  # preconnect hints, not links
    https://ramiyer.tech/?*)  # this site's own pages: check the file, since a new page isn't live until this deploys
      f=".${url#https://ramiyer.tech}"
      if [[ -f $f ]]; then echo "ok   file $url"; else echo "FAIL file $url"; fail=1; fi ;;
    http*)
      code=$(curl -sSL -o /dev/null -m 20 -A "Mozilla/5.0 (link check)" -w "%{http_code}" "$url" || echo 000)
      if [[ $code == 200 || ( $url == *linkedin.com* && $code == 999 ) ]]; then echo "ok   $code $url"; else echo "FAIL $code $url"; fail=1; fi ;;
    /*)
      f=".${url}"; [[ $url == */ ]] && f="${f}index.html"
      if [[ -f $f ]]; then echo "ok   file $url"; else echo "FAIL file $url"; fail=1; fi ;;
  esac
done
exit $fail
