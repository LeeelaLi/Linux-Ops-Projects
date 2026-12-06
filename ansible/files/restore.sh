#!/usr/bin/env bash
set -euo pipefail
ARCHIVE=${1:?usage: restore.sh <backup_xxx.tar.gz>}
LOG=/var/log/ops/backup.log
log() { echo "$(date '+%F %T') [restore] $*" | tee -a "$LOG"; }

[[ -f $ARCHIVE ]] || { echo "archive not found"; exit 1; }
[[ -f $ARCHIVE.sha256 ]] && sha256sum -c "$ARCHIVE.sha256"

START=$(date +%s)
log "START from $ARCHIVE"
systemctl stop flaskapp || true
tar -xzpf "$ARCHIVE" -C /
systemctl daemon-reload
nginx -t
systemctl start flaskapp
systemctl reload nginx
log "OK elapsed=$(( $(date +%s) - START ))s"
