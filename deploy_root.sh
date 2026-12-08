#!/bin/sh
# Deploy root/ (the homepage and its assets) to markos.gaivo.net.
#
# Rebuilds root/index.html, 404.html and 500.html from homepage/ and
# root/sitemap.xml from the published posts, then rsyncs root/ to the web root. The blog lives in
# articles/ on the server and is deployed by articles/Makefile; it is
# excluded here and never touched.
#
# Nothing is deleted on the server unless you pass --delete, and even then
# articles/ stays protected.
#
# Usage:
#   ./deploy_root.sh            # build and upload
#   ./deploy_root.sh -n         # dry run: show what would change
#   ./deploy_root.sh --delete   # also remove remote files missing locally
#
# Pick the server with TARGET (default: vimes):
#   TARGET=zen ./deploy_root.sh     # zen.si, /srv/markos.gaivo.net/public
#   TARGET=vimes ./deploy_root.sh   # vimes.neko.si, /home/markos/gaivo
#
# Any single setting can still be overridden with env vars, e.g.
#   SSH_TARGET_DIR=/tmp/x ./deploy_root.sh
set -eu

TARGET=${TARGET:-vimes}
case "$TARGET" in
    zen)
        DEFAULT_HOST=zen.si
        DEFAULT_DIR=/srv/markos.gaivo.net/public
        ;;
    vimes)
        DEFAULT_HOST=vimes.neko.si
        DEFAULT_DIR=/home/markos/gaivo
        ;;
    *)
        echo "Unknown TARGET '$TARGET' (use zen or vimes)" >&2
        exit 1
        ;;
esac

SSH_HOST=${SSH_HOST:-$DEFAULT_HOST}
SSH_PORT=${SSH_PORT:-}   # empty: use the port from ~/.ssh/config
SSH_USER=${SSH_USER:-markos}
SSH_TARGET_DIR=${SSH_TARGET_DIR:-$DEFAULT_DIR}

RSH=ssh
[ -n "$SSH_PORT" ] && RSH="ssh -p $SSH_PORT"

cd "$(dirname "$0")"

./build_homepage.py
./build_sitemap.py

# The repo keeps the Apache config unhidden as htaccess; it goes live as
# .htaccess. Excluded files (articles/, editor junk) are never deleted remotely.
rsync -e "$RSH" -rvzc --itemize-changes \
    --exclude='/articles/' \
    --exclude='/htaccess' --exclude='/.htaccess' \
    --exclude='.*.swp' --exclude='.DS_Store' \
    "$@" \
    root/ "$SSH_USER@$SSH_HOST:$SSH_TARGET_DIR/"

rsync -e "$RSH" -vzc --itemize-changes \
    $(printf '%s\n' "$@" | grep -x -e '-n' -e '--dry-run' || true) \
    root/htaccess "$SSH_USER@$SSH_HOST:$SSH_TARGET_DIR/.htaccess"
