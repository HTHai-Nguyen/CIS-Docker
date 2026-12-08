#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.24 (Automated, Level 1) - trang 144
# Ensure that the Containerd socket file permissions are set to 660 or more restrictively
# Audit CIS:  stat -c %a /run/containerd/containerd.sock
# Socket không tồn tại -> N/A; là file thường -> MANUAL.
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.24"
TITLE="Containerd socket quyền 660 hoặc chặt hơn"
SOCK="$(containerd_socket)"

if [[ -e "$SOCK" && ! -S "$SOCK" ]]; then
    report "$ID" MANUAL "$TITLE" "$SOCK tồn tại nhưng không phải Unix socket"
else
    check_perm_max "$ID" "$TITLE" "$SOCK" "660"
fi
