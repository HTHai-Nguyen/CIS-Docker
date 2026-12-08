#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.8 (Automated, Level 2) - trang 31
# Ensure auditing is configured for Docker files and directories - containerd.sock
# Audit CIS:  grep 'containerd.sock' /etc/containerd/config.toml ; auditctl -l | grep containerd.sock
# Vị trí socket lấy từ config.toml (mặc định /run/containerd/containerd.sock); không tồn tại -> N/A.
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.8"
TITLE="Có audit rule cho containerd.sock"
check_audit_rule "$ID" "$TITLE" "$(containerd_socket)"
