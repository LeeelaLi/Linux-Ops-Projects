#!/usr/bin/env bash
set -euo pipefail

BACKUP_DIR=/var/backups/ops
KEEP_DAYS=7
LOG=/var/log/ops/backup.log
SOURCES=(
  /var/www /etc/nginx /etc/netplan /etc/ssh/sshd_config.d /etc/sudoers.d
  /etc/fail2ban/jail.local /etc/systemd/system/flaskapp.service
  /opt/flaskapp/app.py /var/lib/flaskapp
)

log() { echo "$(date '+%F %T') [backup] $*" | tee -a "$LOG"; }
trap 'log "FAILED (line $LINENO)"' ERR

exec 9>/var/lock/ops-backup.lock
flock -n 9 || { echo "another backup is running"; exit 1; }

install -d -m 0700 "$BACKUP_DIR"
TS=$(date +%F_%H%M%S)
ARCHIVE="$BACKUP_DIR/backup_${TS}.tar.gz"
START=$(date +%s)
log "START -> $ARCHIVE"

EXISTING=()
for p in "${SOURCES[@]}"; do
  if [[ -e $p ]]; then EXISTING+=("${p#/}"); else log "WARN missing $p"; fi
done

tar -czpf "$ARCHIVE" -C / "${EXISTING[@]}" 2>>"$LOG"
sha256sum "$ARCHIVE" > "$ARCHIVE.sha256"
find "$BACKUP_DIR" -name 'backup_*' -mtime +"$KEEP_DAYS" -delete

log "OK size=$(du -h "$ARCHIVE" | cut -f1) elapsed=$(( $(date +%s) - START ))s"
