#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.11 (Automated, Level 2) - trang 37
# Ensure auditing is configured for Docker files and directories - /etc/docker/daemon.json
# Audit CIS:  auditctl -l | grep /etc/docker/daemon.json
# daemon.json không tồn tại -> N/A (theo CIS).
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.11"
TITLE="Có audit rule cho file daemon.json"
check_audit_rule "$ID" "$TITLE" "$CIS_DAEMON_JSON"
