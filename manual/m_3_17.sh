#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.17 (Manual) - trang 130
# CIS xếp Manual, nhưng quy tắc đánh giá rõ ràng nên đã có check tự động:
#   checks/check_3_17.sh  -> script này ghi bằng chứng thô theo lệnh Audit của CIS
#   rồi gọi lại đúng check đó (không viết lại logic).
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"
raw_sh "stat -c %U:%G $CIS_DAEMON_JSON | grep -v root:root"
exec bash "$(dirname "$(readlink -f "$0")")/../checks/check_3_17.sh"
