#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.18 (Manual, Level 2) - trang 132
# Ensure that daemon.json file permissions are set to 644 or more restrictive
# Audit CIS:  stat -c %a /etc/docker/daemon.json      Remediation: chmod 644 /etc/docker/daemon.json
# CIS: không có daemon.json -> không áp dụng (N/A).
# Phụ trách: Người 2 (hợp nhất vào cisdock bởi Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.18"
TITLE="daemon.json quyền 644 hoặc chặt hơn"
FILE="$CIS_DAEMON_JSON"

if [[ ! -e "$FILE" ]]; then
    report "$ID" N/A "$TITLE" "$FILE không tồn tại (CIS: không áp dụng)"
else
    check_perm_max "$ID" "$TITLE" "$FILE" "644"
fi
