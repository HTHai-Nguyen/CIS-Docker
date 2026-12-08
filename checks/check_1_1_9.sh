#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.9 (Automated, Level 2) - trang 33
# Ensure auditing is configured for Docker files and directories - docker.sock
# Audit CIS:  auditctl -l | grep docker.sock
# Socket không tồn tại -> N/A. /var/run là symlink tới /run nên rule ghi theo đường dẫn nào cũng được chấp nhận.
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.9"
TITLE="Có audit rule cho docker.sock"
check_audit_rule "$ID" "$TITLE" "$CIS_DOCKER_SOCKET"
