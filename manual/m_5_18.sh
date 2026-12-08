#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 5.18 (Manual, Level 1) - trang 205
# Ensure that host devices are not directly exposed to containers
# Audit CIS:  docker ps --quiet --all | xargs docker inspect --format '{{ .Id }}: Devices={{ .HostConfig.Devices }}'
#             -> [] nghĩa là không có thiết bị host.
# Đề xuất: mọi container Devices rỗng -> PASS ; có thiết bị -> MANUAL (CIS yêu cầu người
#          kiểm tra xác nhận thiết bị có thật sự cần và quyền rwm có hợp lý không).
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="5.18"
TITLE="Không cấp trực tiếp thiết bị host cho container"

raw_sh "docker ps --quiet --all | xargs -r docker inspect --format '{{ .Id }}: Devices={{ .HostConfig.Devices }}'"
rows="$(container_rows)"; rc=$?
(( rc == 0 )) || { report "$ID" MANUAL "$TITLE" "$rows"; exit; }
[[ -z "$rows" ]] && { report "$ID" N/A "$TITLE" "không có container nào trên host"; exit; }

total="$(grep -c . <<<"$rows")"; dev=""
while IFS='|' read -r name _ _ _ _ _ _ devices _; do
    [[ "$devices" == "[]" || "$devices" == "null" || -z "$devices" ]] && continue
    d="$(grep -oE '"PathOnHost":"[^"]*","PathInContainer":"[^"]*","CgroupPermissions":"[^"]*"' <<<"$devices"         | sed -E 's/"PathOnHost":"([^"]*)","PathInContainer":"([^"]*)","CgroupPermissions":"([^"]*)"/\1:\2:\3/' | paste -sd' ' -)"
    dev+="${dev:+; }${name#/} ${d:-$devices}"
done <<<"$rows"
if [[ -n "$dev" ]]; then
    report "$ID" MANUAL "$TITLE" "container có thiết bị host: $dev -> người kiểm tra xác nhận thiết bị có cần không và bỏ quyền 'm' nếu không cần"
else
    report "$ID" PASS "$TITLE" "$total container, tất cả Devices=[]"
fi
