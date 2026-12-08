#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 5.27 (Manual, Level 1) - trang 223
# Ensure that container health is checked at runtime
# Audit CIS:  docker ps --quiet | xargs docker inspect --format '{{ .Id }}: Health={{ .State.Health.Status }}'
#             -> mọi container đang chạy phải báo cáo trạng thái health.
# Đề xuất: container không có HEALTHCHECK -> FAIL ; unhealthy -> FAIL ; healthy/starting -> đạt.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="5.27"
TITLE="Container có health check khi chạy"

raw_sh "docker ps --quiet | xargs -r docker inspect --format '{{ .Id }}: Health={{if .State.Health}}{{ .State.Health.Status }}{{else}}No HEALTHCHECK{{end}}'"
rows="$(container_rows)"; rc=$?
(( rc == 0 )) || { report "$ID" MANUAL "$TITLE" "$rows"; exit; }
[[ -z "$rows" ]] && { report "$ID" N/A "$TITLE" "không có container nào trên host"; exit; }
running="$(awk -F'|' '$2=="true"' <<<"$rows")"
[[ -z "$running" ]] && { report "$ID" N/A "$TITLE" "không có container ĐANG CHẠY (lệnh Audit CIS chỉ xét container đang chạy)"; exit; }

total="$(grep -c . <<<"$running")"
none="$(awk -F'|' '$11=="none" {sub(/^\//,"",$1); print $1}' <<<"$running" | paste -sd, - | sed 's/,/, /g')"
sick="$(awk -F'|' '$11=="unhealthy" {sub(/^\//,"",$1); print $1}' <<<"$running" | paste -sd, - | sed 's/,/, /g')"
ok="$(awk -F'|' '$11=="healthy" || $11=="starting" {sub(/^\//,"",$1); print $1"("$11")"}' <<<"$running" | paste -sd, - | sed 's/,/, /g')"
if [[ -n "$none$sick" ]]; then
    report "$ID" FAIL "$TITLE" "${none:+không có HEALTHCHECK: $none}${none:+${sick:+; }}${sick:+unhealthy: $sick}${ok:+; có health: $ok} -> sửa: thêm HEALTHCHECK vào Dockerfile hoặc --health-cmd / healthcheck: trong compose"
else
    report "$ID" PASS "$TITLE" "$total container đang chạy đều báo cáo health: $ok"
fi
