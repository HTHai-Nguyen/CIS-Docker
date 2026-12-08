#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.18 (Automated, Level 2) - trang 51
# Ensure auditing is configured for Docker files and directories - /usr/bin/runc
# Audit CIS:  auditctl -l | grep /usr/bin/runc
# Không tồn tại -> N/A.
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.18"
TITLE="Có audit rule cho binary runc"
check_audit_rule "$ID" "$TITLE" "$CIS_BIN_DIR/runc"
