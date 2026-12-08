#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.16 (Automated, Level 1) - trang 128
# Docker socket quyền 660 hoặc chặt hơn
# Audit CIS:  stat -c %a /var/run/docker.sock      Remediation: chmod 660 /var/run/docker.sock
# Socket không tồn tại -> N/A (Docker không chạy hoặc dùng đường dẫn khác).
# Đường dẫn socket là file nhưng không phải socket -> MANUAL (cần người xem xét).
# Chỉ KIỂM TRA, không tự sửa (giai đoạn giữa kỳ); lệnh sửa được gợi ý trong evidence.
# Phụ trách: Người 3 (hợp nhất vào cisdock bởi Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.16"
TITLE="Docker socket quyền 660 hoặc chặt hơn"
SOCK="$CIS_DOCKER_SOCKET"

if [[ -e "$SOCK" && ! -S "$SOCK" ]]; then
    report "$ID" MANUAL "$TITLE" "$SOCK tồn tại nhưng không phải Unix socket"
else
    check_perm_max "$ID" "$TITLE" "$SOCK" "660"
fi
