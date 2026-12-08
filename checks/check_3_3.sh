#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.3 (Automated, Level 1) - trang 102
# Ensure that docker.socket file ownership is set to root:root
# Audit CIS:  systemctl show -p FragmentPath docker.socket ; stat -c %U:%G <path> | grep -v root:root
# Unit file không tồn tại -> N/A (theo CIS).
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.3"
TITLE="docker.socket owner là root:root"

CIS_EVIDENCE_NOTE="$(unit_lookup_note)"; export CIS_EVIDENCE_NOTE
path="$(find_unit_file docker.socket)"; rc=$?
case $rc in
    0) check_owner "$ID" "$TITLE" "$path" "root:root" ;;
    1) report "$ID" N/A "$TITLE" "docker.socket không có unit file (FragmentPath='${path}')" ;;
    *) report "$ID" MANUAL "$TITLE" "không xác định được vị trí docker.socket (không có systemd?)" ;;
esac
