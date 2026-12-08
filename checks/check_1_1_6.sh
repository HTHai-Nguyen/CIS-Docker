#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.6 (Automated, Level 1) - trang 27
# Ensure auditing is configured for Docker files and directories - /etc/docker
# Audit CIS:  auditctl -l | grep /etc/docker
# Thư mục không tồn tại -> N/A.
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.6"
TITLE="Có audit rule cho thư mục /etc/docker"
check_audit_rule "$ID" "$TITLE" "$CIS_ETC_DOCKER_DIR"
