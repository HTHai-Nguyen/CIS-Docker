#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.3 (Automated, Level 1) - trang 21
# Ensure auditing is configured for the Docker daemon
# Audit CIS:  auditctl -l | grep /usr/bin/dockerd
# Binary dockerd không tồn tại -> N/A.
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.3"
TITLE="Có audit rule cho Docker daemon (dockerd)"
check_audit_rule "$ID" "$TITLE" "$CIS_BIN_DIR/dockerd"
