#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 2.15 (Manual, Level 1) - trang 87
# Ensure containers are restricted from acquiring new privileges
# Audit CIS:  ps -ef | grep dockerd  -> có --no-new-privileges (không phải =false)
#             và xem /etc/docker/daemon.json
# Đề xuất: dockerd có --no-new-privileges HOẶC daemon.json "no-new-privileges": true -> PASS.
# Xác minh runtime (tùy chọn): đặt CIS_NNP_IMAGE=alpine:3.20 để chạy 1 container tạm
#   và đọc NoNewPrivs trong /proc/1/status (phải là 1).
# Đây là tiêu chí DUY NHẤT nhóm thực hiện remediation (thủ công, xem README).
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="2.15"
TITLE="Container bị hạn chế nhận thêm đặc quyền (no-new-privileges)"

raw_sh "ps -ef | grep '[d]ockerd'"
raw_sh "cat $CIS_DAEMON_JSON"
raw_sh "docker info --format '{{json .SecurityOptions}}'"

args="$(dockerd_args)" || { report "$ID" MANUAL "$TITLE" "không thấy tiến trình dockerd -> không đọc được tham số khởi động"; exit; }
flag="không đặt"
if grep -qE -- '--no-new-privileges=false' <<<"$args"; then flag="false"
elif grep -qE -- '--no-new-privileges( |=true|$)' <<<"$args"; then flag="true"; fi
json="không đặt"
[[ -e "$CIS_DAEMON_JSON" ]] && { v="$(json_value "$CIS_DAEMON_JSON" no-new-privileges)"; [[ -n "$v" ]] && json="$v"; }

runtime=""
if [[ -n "${CIS_NNP_IMAGE:-}" ]]; then
    nnp="$(docker run --rm "$CIS_NNP_IMAGE" sh -c 'grep "^NoNewPrivs:" /proc/1/status' 2>&1 | awk '/NoNewPrivs/ {print $2}')"
    raw_sh "docker run --rm $CIS_NNP_IMAGE sh -c 'grep \"^NoNewPrivs:\" /proc/1/status'"
    runtime="; runtime NoNewPrivs=${nnp:-không đọc được}"
fi
ev="dockerd --no-new-privileges: $flag; daemon.json no-new-privileges: $json$runtime"

if [[ "$flag" == false ]]; then
    report "$ID" FAIL "$TITLE" "$ev -> tham số dockerd tắt tường minh"
elif [[ "$flag" == true || "$json" == true ]]; then
    if [[ -n "$runtime" && "$runtime" != *"=1" ]]; then
        report "$ID" MANUAL "$TITLE" "$ev -> cấu hình bật nhưng runtime không xác nhận được, cần xem lại (đã restart docker chưa?)"
    else
        report "$ID" PASS "$TITLE" "$ev"
    fi
else
    report "$ID" FAIL "$TITLE" "$ev -> sửa: thêm \"no-new-privileges\": true vào daemon.json, dockerd --validate, restart docker"
fi
