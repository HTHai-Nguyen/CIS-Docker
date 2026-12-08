#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.15 (Automated, Level 2) - trang 45
# Ensure auditing is configured for Docker files and directories - /usr/bin/containerd-shim
# Audit CIS:  auditctl -l | grep /usr/bin/containerd-shim
# Bản containerd mới không còn file này -> N/A (theo CIS).
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.15"
TITLE="Có audit rule cho binary containerd-shim"
check_audit_rule "$ID" "$TITLE" "$CIS_BIN_DIR/containerd-shim"
