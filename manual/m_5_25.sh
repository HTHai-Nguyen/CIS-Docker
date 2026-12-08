#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 5.25 (Manual, Level 1) - trang 219
# Ensure that cgroup usage is confirmed
# Audit CIS:  docker ps --quiet --all | xargs docker inspect --format '{{ .Id }}: CgroupParent={{ .HostConfig.CgroupParent }}'
#             -> rỗng: chạy trong cgroup mặc định của docker (đạt) ; giá trị khác: không đạt.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="5.25"
TITLE="Container chạy trong cgroup mặc định"

raw_sh "docker info --format 'CgroupDriver={{.CgroupDriver}} CgroupVersion={{.CgroupVersion}}'"
raw_sh "docker ps --quiet --all | xargs -r docker inspect --format '{{ .Id }}: CgroupParent={{ .HostConfig.CgroupParent }}'"
rows="$(container_rows)"; rc=$?
(( rc == 0 )) || { report "$ID" MANUAL "$TITLE" "$rows"; exit; }
[[ -z "$rows" ]] && { report "$ID" N/A "$TITLE" "không có container nào trên host"; exit; }

total="$(grep -c . <<<"$rows")"
bad="$(awk -F'|' '$10!="" {sub(/^\//,"",$1); print $1"("$10")"}' <<<"$rows" | paste -sd, - | sed 's/,/, /g')"
if [[ -n "$bad" ]]; then
    report "$ID" FAIL "$TITLE" "container dùng --cgroup-parent tùy chỉnh: $bad -> sửa: không dùng --cgroup-parent trừ khi thật sự cần"
else
    report "$ID" PASS "$TITLE" "$total container, tất cả CgroupParent rỗng (cgroup mặc định của docker)"
fi
