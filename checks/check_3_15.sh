#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.15 (Automated, Level 1) - trang 126
# Docker socket owner là root:docker
# Audit CIS:  stat -c %U:%G /var/run/docker.sock \| grep -v root:docker   (không được in gì)
# Socket không tồn tại -> N/A (Docker không chạy hoặc dùng đường dẫn khác).
# Đường dẫn socket là file nhưng không phải socket -> MANUAL (cần người xem xét).
# Chỉ KIỂM TRA, không tự sửa (giai đoạn giữa kỳ); lệnh sửa được gợi ý trong evidence.
# Phụ trách: Người 3 (hợp nhất vào cisdock bởi Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.15"
TITLE="Docker socket owner là root:docker"
SOCK="$CIS_DOCKER_SOCKET"

if [[ -e "$SOCK" && ! -S "$SOCK" ]]; then
    report "$ID" MANUAL "$TITLE" "$SOCK tồn tại nhưng không phải Unix socket"
else
    check_owner "$ID" "$TITLE" "$SOCK" "root:docker"
fi
