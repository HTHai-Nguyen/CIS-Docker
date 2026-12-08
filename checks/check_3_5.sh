#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.5 (Automated, Level 1)
# Ensure that the /etc/docker directory ownership is set to root:root
# Audit CIS:  stat -c %U:%G /etc/docker | grep -v root:root   (không được in gì)
# CIS không nói rõ trường hợp thư mục không tồn tại -> dùng CIS_MISSING_STATUS
# (mặc định N/A, nhóm có thể đặt MANUAL).
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="3.5"
TITLE="/etc/docker owner là root:root"
DIR="$CIS_ETC_DOCKER_DIR"

if [[ -e "$DIR" && ! -d "$DIR" ]]; then
    report "$ID" FAIL "$TITLE" "$DIR tồn tại nhưng không phải thư mục"
else
    check_owner "$ID" "$TITLE" "$DIR" "root:root"
fi
