#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.23 (Automated, Level 1) - trang 142
# Ensure that the Containerd socket file ownership is set to root:root
# Audit CIS:  stat -c %U:%G /run/containerd/containerd.sock | grep -v root:root
# Socket không tồn tại -> N/A; là file thường -> MANUAL.
# Phụ trách: bổ sung (Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.23"
TITLE="Containerd socket owner là root:root"
SOCK="$(containerd_socket)"

if [[ -e "$SOCK" && ! -S "$SOCK" ]]; then
    report "$ID" MANUAL "$TITLE" "$SOCK tồn tại nhưng không phải Unix socket"
else
    check_owner "$ID" "$TITLE" "$SOCK" "root:root"
fi
