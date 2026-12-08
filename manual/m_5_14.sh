#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 5.14 (Manual, Level 1) - trang 197
# Ensure that incoming container traffic is bound to a specific host interface
# Audit CIS:  docker ps --quiet | xargs docker inspect --format '{{ .Id }}: Ports={{ .NetworkSettings.Ports }}'
#             -> cổng công bố KHÔNG được bind vào địa chỉ wildcard 0.0.0.0
# Đề xuất: có cổng bind 0.0.0.0 / :: / rỗng -> FAIL ; container không công bố cổng -> không xét.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="5.14"
TITLE="Cổng container bind vào interface cụ thể của host"

raw_sh "docker ps --quiet | xargs -r docker inspect --format '{{ .Id }}: Ports={{ .NetworkSettings.Ports }}'"
rows="$(container_rows)"; rc=$?
(( rc == 0 )) || { report "$ID" MANUAL "$TITLE" "$rows"; exit; }
[[ -z "$rows" ]] && { report "$ID" N/A "$TITLE" "không có container nào trên host"; exit; }
running="$(awk -F'|' '$2=="true"' <<<"$rows")"
[[ -z "$running" ]] && { report "$ID" N/A "$TITLE" "không có container ĐANG CHẠY (lệnh Audit CIS chỉ xét container đang chạy)"; exit; }

bad=""; good=""; pub=0
while IFS='|' read -r name _ _ _ _ _ ports _; do
    name="${name#/}"
    # mỗi ánh xạ: {"HostIp":"0.0.0.0","HostPort":"8088"} -> "0.0.0.0:8088"
    maps="$(grep -oE '"HostIp":"[^"]*","HostPort":"[^"]*"' <<<"$ports" | sed -E 's/"HostIp":"([^"]*)","HostPort":"([^"]*)"/\1:\2/')"
    [[ -z "$maps" ]] && continue
    pub=$((pub+1))
    while read -r m; do
        ip="${m%:*}"
        if [[ -z "$ip" || "$ip" == "0.0.0.0" || "$ip" == "::" ]]; then bad+="${bad:+, }$name ${m/#:/*:}"
        else good+="${good:+, }$name $m"; fi
    done <<<"$maps"
done <<<"$running"

total="$(grep -c . <<<"$running")"
if [[ -n "$bad" ]]; then
    report "$ID" FAIL "$TITLE" "cổng bind mọi interface: $bad${good:+; bind cụ thể: $good} -> sửa: -p <IP host>:<cổng>:<cổng container>, vd -p 127.0.0.1:8088:80"
elif (( pub == 0 )); then
    report "$ID" PASS "$TITLE" "$total container đang chạy, không container nào công bố cổng ra host"
else
    report "$ID" PASS "$TITLE" "mọi cổng công bố đều bind vào địa chỉ cụ thể: $good"
fi
