#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 2.3 (Manual, Level 1) - trang 63
# Ensure the logging level is set to 'info'
# Audit CIS:  xem tham số khởi động của dockerd và grep "log-level" /etc/docker/daemon.json
#             -> --log-level không có, hoặc có thì phải là info.
# Đề xuất: cả hai nguồn không đặt hoặc đặt "info" -> PASS ; đặt mức khác -> FAIL ;
#          không đọc được tham số dockerd (daemon không chạy) -> MANUAL.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="2.3"
TITLE="Docker daemon log-level là info"

raw_sh "ps -ef | grep '[d]ockerd'"
raw_sh "grep 'log-level' $CIS_DAEMON_JSON"
raw_sh "systemctl show -p ExecStart docker.service"

args="$(dockerd_args)" || { report "$ID" MANUAL "$TITLE" "không thấy tiến trình dockerd -> không đọc được tham số khởi động"; exit; }
flag="$(grep -oE -- '(-l|--log-level)[= ]+[a-z]+' <<<"$args" | head -n1 | sed -E 's/^(-l|--log-level)[= ]+//')"
if [[ -e "$CIS_DAEMON_JSON" ]]; then json="$(json_value "$CIS_DAEMON_JSON" log-level)"; jsrc="$CIS_DAEMON_JSON"
else json=""; jsrc="$CIS_DAEMON_JSON (không tồn tại)"; fi

ev="tham số dockerd: ${flag:-không đặt}; $jsrc log-level: ${json:-không đặt}"
bad=""
[[ -n "$flag" && "$flag" != info ]] && bad+=" --log-level=$flag"
[[ -n "$json" && "$json" != info ]] && bad+=" daemon.json log-level=$json"
if [[ -n "$bad" ]]; then
    report "$ID" FAIL "$TITLE" "$ev ->$bad khác info -> sửa: đặt \"log-level\": \"info\" trong daemon.json"
else
    report "$ID" PASS "$TITLE" "$ev (mặc định của Docker là info)"
fi
