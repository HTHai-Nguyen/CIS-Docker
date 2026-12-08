#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 5.32 (Manual) - trang 235
# CIS xếp Manual, nhưng quy tắc đánh giá rõ ràng nên đã có check tự động:
#   checks/check_5_32.sh  -> script này ghi bằng chứng thô theo lệnh Audit của CIS
#   rồi gọi lại đúng check đó (không viết lại logic).
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"
raw_sh "docker ps --quiet --all | xargs -r docker inspect --format '{{ .Id }}: Volumes={{ .Mounts }}' | grep docker.sock"
exec bash "$(dirname "$(readlink -f "$0")")/../checks/check_5_32.sh"
