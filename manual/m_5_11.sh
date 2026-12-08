#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 5.11 (Manual, Level 1) - trang 190
# Ensure that the memory usage for containers is limited
# Audit CIS:  docker ps --quiet --all | xargs docker inspect --format '{{ .Id }}: Memory={{ .HostConfig.Memory }}'
#             -> 0 nghĩa là KHÔNG giới hạn bộ nhớ.
# Đề xuất: có container Memory=0 -> FAIL.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="5.11"
TITLE="Giới hạn bộ nhớ cho container"

raw_sh "docker ps --quiet --all | xargs -r docker inspect --format '{{ .Id }}: Memory={{ .HostConfig.Memory }}'"
rows="$(container_rows)"; rc=$?
(( rc == 0 )) || { report "$ID" MANUAL "$TITLE" "$rows"; exit; }
[[ -z "$rows" ]] && { report "$ID" N/A "$TITLE" "không có container nào trên host"; exit; }

total="$(grep -c . <<<"$rows")"
bad="$(awk -F'|' '$6=="0" || $6=="" {sub(/^\//,"",$1); print $1}' <<<"$rows" | paste -sd, - | sed 's/,/, /g')"
good="$(awk -F'|' '$6!="0" && $6!="" {sub(/^\//,"",$1); printf "%s(%dMiB)\n", $1, $6/1048576}' <<<"$rows" | paste -sd, - | sed 's/,/, /g')"
if [[ -n "$bad" ]]; then
    report "$ID" FAIL "$TITLE" "$(tr ',' '\n' <<<"$bad" | grep -c .)/$total container không giới hạn bộ nhớ (Memory=0): $bad -> sửa: chạy với --memory (vd --memory 256m) hoặc mem_limit trong compose"
else
    report "$ID" PASS "$TITLE" "$total container đều có giới hạn: $good"
fi
