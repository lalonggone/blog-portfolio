#!/usr/bin/env bash
#
# Deploy the Hugo site to https://laura.longgone.dev
# (static files served by nginx on the ionos VPS).
#
# Usage:  ./deploy.sh
#
set -euo pipefail
cd "$(dirname "$0")"

REMOTE="ionos:/var/www/laura.longgone.dev/"

echo "==> Stopping any running 'hugo server' (it writes drafts into public/ and would clobber the build)"
pkill -x hugo 2>/dev/null || true

echo "==> Clean production build (drafts excluded)"
rm -rf public resources
hugo --gc --minify

echo "==> Syncing public/ -> ${REMOTE}"
rsync -az --delete public/ "${REMOTE}"

echo "==> Fixing ownership on the server"
ssh ionos 'chown -R www-data:www-data /var/www/laura.longgone.dev'

echo "==> Done. Live at https://laura.longgone.dev"
