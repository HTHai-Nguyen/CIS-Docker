#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 5.22 (Manual, Level 1) - trang 213
# Ensure the default seccomp profile is not Disabled
# Audit CIS:  docker ps --quiet --all | xargs docker inspect --format '{{ .Id }}: SecurityOpt={{ .HostConfig.SecurityOpt }}'
#             -> <no value> hoặc profile tùy chỉnh là đạt ; [seccomp:unconfined] là không đạt.
# Bổ sung: docker info phải báo cáo seccomp (kernel có hỗ trợ).
# Đề xuất: có container seccomp unconfined -> FAIL ; engine không có seccomp -> MANUAL.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="5.22"
TITLE="Không vô hiệu hóa seccomp profile mặc định"

raw_sh "docker info --format '{{json .SecurityOptions}}'"
raw_sh "docker ps --quiet --all | xargs -r docker inspect --format '{{ .Id }}: SecurityOpt={{ .HostConfig.SecurityOpt }}'"
rows="$(container_rows)"; rc=$?
(( rc == 0 )) || { report "$ID" MANUAL "$TITLE" "$rows"; exit; }
[[ -z "$rows" ]] && { report "$ID" N/A "$TITLE" "không có container nào trên host"; exit; }

engine="$(docker info --format '{{json .SecurityOptions}}' 2>/dev/null)"
prof="$(grep -oE 'name=seccomp,profile=[^"]*' <<<"$engine" | head -n1)"
total="$(grep -c . <<<"$rows")"
bad="$(awk -F'|' '$9 ~ /seccomp[:=]unconfined/ {sub(/^\//,"",$1); print $1}' <<<"$rows" | paste -sd, - | sed 's/,/, /g')"
if [[ -n "$bad" ]]; then
    report "$ID" FAIL "$TITLE" "container chạy seccomp=unconfined: $bad (engine: ${prof:-không báo seccomp}) -> sửa: tạo lại container không dùng --security-opt seccomp=unconfined"
elif [[ -z "$prof" ]]; then
    report "$ID" MANUAL "$TITLE" "docker info không báo cáo seccomp ($engine) -> kiểm tra kernel có hỗ trợ seccomp không"
else
    report "$ID" PASS "$TITLE" "engine: $prof; $total container, không container nào tắt seccomp"
fi
