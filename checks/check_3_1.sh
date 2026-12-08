#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.1 (Automated, Level 1)
# Ensure that the docker.service file ownership is set to root:root
# Audit CIS:  systemctl show -p FragmentPath docker.service
#             stat -c %U:%G <path> | grep -v root:root   (không được in gì)
# File không tồn tại -> không áp dụng (N/A) theo CIS.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.1"
TITLE="docker.service owner là root:root"

CIS_EVIDENCE_NOTE="$(unit_lookup_note)"; export CIS_EVIDENCE_NOTE
path="$(find_unit_file docker.service)"; rc=$?
case $rc in
    0) check_owner "$ID" "$TITLE" "$path" "root:root" ;;
    1) report "$ID" N/A "$TITLE" "docker.service không có unit file (FragmentPath='${path}')" ;;
    *) report "$ID" MANUAL "$TITLE" "không xác định được vị trí docker.service (không có systemd?)" ;;
esac
