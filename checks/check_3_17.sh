#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.17 (Manual, Level 2) - trang 130
# Ensure that the daemon.json file ownership is set to root:root
# Audit CIS:  stat -c %U:%G /etc/docker/daemon.json | grep -v root:root   (không được in gì)
# CIS: không có daemon.json -> không áp dụng (N/A).
# CIS xếp "Manual" vì file có thể không tồn tại; khi file có mặt thì kiểm tra được tự động.
# Phụ trách: Người 2 (hợp nhất vào cisdock bởi Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.17"
TITLE="daemon.json owner là root:root"
FILE="$CIS_DAEMON_JSON"

if [[ ! -e "$FILE" ]]; then
    report "$ID" N/A "$TITLE" "$FILE không tồn tại (CIS: không áp dụng)"
else
    check_owner "$ID" "$TITLE" "$FILE" "root:root"
fi
