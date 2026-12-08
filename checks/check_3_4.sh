#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.4 (Automated, Level 1) - trang 104
# Ensure that docker.socket file permissions are set to 644 or more restrictive
# Audit CIS:  systemctl show -p FragmentPath docker.socket ; stat -c %a <path>
# Unit file không tồn tại -> N/A (theo CIS).
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.4"
TITLE="docker.socket quyền 644 hoặc chặt hơn"

CIS_EVIDENCE_NOTE="$(unit_lookup_note)"; export CIS_EVIDENCE_NOTE
path="$(find_unit_file docker.socket)"; rc=$?
case $rc in
    0) check_perm_max "$ID" "$TITLE" "$path" "644" ;;
    1) report "$ID" N/A "$TITLE" "docker.socket không có unit file (FragmentPath='${path}')" ;;
    *) report "$ID" MANUAL "$TITLE" "không xác định được vị trí docker.socket (không có systemd?)" ;;
esac
