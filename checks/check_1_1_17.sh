#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.17 (Automated, Level 2) - trang 49
# Ensure auditing is configured for Docker files and directories - /usr/bin/containerd-shim-runc-v2
# Audit CIS:  auditctl -l | grep /usr/bin/containerd-shim-runc-v2
# Không tồn tại -> N/A.
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.17"
TITLE="Có audit rule cho binary containerd-shim-runc-v2"
check_audit_rule "$ID" "$TITLE" "$CIS_BIN_DIR/containerd-shim-runc-v2"
