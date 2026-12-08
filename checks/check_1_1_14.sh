#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.14 (Automated, Level 2) - trang 43
# Ensure auditing is configured for Docker files and directories - /usr/bin/containerd
# Audit CIS:  auditctl -l | grep /usr/bin/containerd
# Không tồn tại -> N/A. So khớp trọn đường dẫn để rule của containerd-shim không bị tính nhầm.
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.14"
TITLE="Có audit rule cho binary containerd"
check_audit_rule "$ID" "$TITLE" "$CIS_BIN_DIR/containerd"
