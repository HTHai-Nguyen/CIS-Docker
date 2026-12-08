#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.7 (Automated, Level 2) - trang 29
# Ensure auditing is configured for Docker files and directories - docker.service
# Audit CIS:  systemctl show -p FragmentPath docker.service ; auditctl -l | grep docker.service
# Unit file không tồn tại -> N/A (theo CIS).
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.7"
TITLE="Có audit rule cho file docker.service"
CIS_EVIDENCE_NOTE="$(unit_lookup_note)"; export CIS_EVIDENCE_NOTE
path="$(find_unit_file docker.service)"; rc=$?
case $rc in
    0) check_audit_rule "$ID" "$TITLE" "$path" ;;
    1) report "$ID" N/A "$TITLE" "docker.service không có unit file (FragmentPath='${path}')" ;;
    *) report "$ID" MANUAL "$TITLE" "không xác định được vị trí docker.service (không có systemd?)" ;;
esac
