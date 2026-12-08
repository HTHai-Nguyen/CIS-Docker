#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.6 (Automated, Level 1) - trang 108
# Ensure that /etc/docker directory permissions are set to 755 or more restrictively
# Audit CIS:  stat -c %a /etc/docker      Remediation: chmod 755 /etc/docker
# Thư mục không tồn tại -> N/A (thống nhất với 3.5, đổi được qua CIS_MISSING_STATUS).
# Phụ trách: Người 2 (hợp nhất vào cisdock bởi Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.6"
TITLE="/etc/docker quyền 755 hoặc chặt hơn"
DIR="$CIS_ETC_DOCKER_DIR"

if [[ -e "$DIR" && ! -d "$DIR" ]]; then
    report "$ID" FAIL "$TITLE" "$DIR tồn tại nhưng không phải thư mục"
else
    check_perm_max "$ID" "$TITLE" "$DIR" "755"
fi
