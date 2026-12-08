#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.2 (Automated, Level 1)
# Ensure that docker.service file permissions are appropriately set
# Mô tả CIS: quyền phải là 644 hoặc chặt hơn.
# Audit CIS:  systemctl show -p FragmentPath docker.service
#             stat -c %a <path>
# File không tồn tại -> không áp dụng (N/A) theo CIS.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.2"
TITLE="docker.service quyền 644 hoặc chặt hơn"

CIS_EVIDENCE_NOTE="$(unit_lookup_note)"; export CIS_EVIDENCE_NOTE
path="$(find_unit_file docker.service)"; rc=$?
case $rc in
    0) check_perm_max "$ID" "$TITLE" "$path" "644" ;;
    1) report "$ID" N/A "$TITLE" "docker.service không có unit file (FragmentPath='${path}')" ;;
    *) report "$ID" MANUAL "$TITLE" "không xác định được vị trí docker.service (không có systemd?)" ;;
esac
