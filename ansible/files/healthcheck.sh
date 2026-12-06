#!/usr/bin/env bash
set -uo pipefail

LOG=/var/log/ops/healthcheck.log
DISK_WARN=80; DISK_CRIT=90
MEM_WARN=85
SERVICES=(ssh nginx flaskapp fail2ban ufw)
PORTS=(22 80 5000)
URLS=(http://127.0.0.1/ http://127.0.0.1/api/health)
RC=0

log() {
  local lvl=$1; shift
  echo "$(date '+%F %T') [$lvl] $*" | tee -a "$LOG"
  [[ $lvl == CRIT ]] && RC=2
  [[ $lvl == WARN && $RC -lt 1 ]] && RC=1
  return 0
}

# 磁盘
while read -r pct mount; do
  p=${pct%\%}
  if   (( p >= DISK_CRIT )); then log CRIT "disk $mount ${p}%"
  elif (( p >= DISK_WARN )); then log WARN "disk $mount ${p}%"
  else                            log OK   "disk $mount ${p}%"; fi
done < <(df -P -x tmpfs -x devtmpfs -x squashfs -x overlay | awk 'NR>1 {print $5, $6}')

# 内存（已用百分比，按 available 计算）
mem=$(free | awk '/^Mem:/ {printf "%d", ($2-$7)/$2*100}')
if (( mem >= MEM_WARN )); then log WARN "memory used ${mem}%"; else log OK "memory used ${mem}%"; fi

# 服务
for s in "${SERVICES[@]}"; do
  if systemctl is-active --quiet "$s"; then log OK "service $s active"
  else log CRIT "service $s NOT active"; fi
done

# 端口
for p in "${PORTS[@]}"; do
  if ss -H -ltn "sport = :$p" | grep -q .; then log OK "port $p listening"
  else log CRIT "port $p NOT listening"; fi
done

# HTTP 探测
for u in "${URLS[@]}"; do
  code=$(curl -s -o /dev/null -m 3 -w '%{http_code}' "$u" || true)
  if [[ $code == 200 ]]; then log OK "http $u $code"; else log CRIT "http $u $code"; fi
done

exit $RC
