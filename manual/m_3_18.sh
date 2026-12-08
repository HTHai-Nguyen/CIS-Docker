#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 3.18 (Manual) - trang 132
# CIS xếp Manual, nhưng quy tắc đánh giá rõ ràng nên đã có check tự động:
#   checks/check_3_18.sh  -> script này ghi bằng chứng thô theo lệnh Audit của CIS
#   rồi gọi lại đúng check đó (không viết lại logic).
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"
raw_sh "stat -c %a $CIS_DAEMON_JSON"
exec bash "$(dirname "$(readlink -f "$0")")/../checks/check_3_18.sh"
