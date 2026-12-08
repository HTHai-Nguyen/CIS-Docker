#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 5.5 (Level 1) - trang 178
# Ensure that privileged containers are not used
# Audit CIS:  docker ps --quiet --all | xargs docker inspect \
#               --format '{{ .Id }}: Privileged={{ .HostConfig.Privileged }}'
#             -> mọi container phải là Privileged=false
# Kiểm tra cả container đã dừng (có thể start lại). Không có container -> N/A.
# Phụ trách: Người 4 (hợp nhất vào cisdock bởi Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="5.5"
TITLE="Không dùng privileged container"

ids="$(list_containers)" || { report "$ID" MANUAL "$TITLE" "$ids"; exit; }
[[ -z "$ids" ]] && { report "$ID" N/A "$TITLE" "không có container nào trên host"; exit; }

# shellcheck disable=SC2086
if ! info="$(docker inspect --format '{{.Name}} Privileged={{.HostConfig.Privileged}}' $ids 2>&1)"; then
    report "$ID" MANUAL "$TITLE" "docker inspect lỗi: $(join_lines "$info")"; exit
fi

total="$(grep -c . <<<"$info")"
bad="$(grep 'Privileged=true' <<<"$info" | awk '{print $1}')"
if [[ -n "$bad" ]]; then
    report "$ID" FAIL "$TITLE" "$(grep -c . <<<"$bad")/$total container privileged: $(join_lines "$bad") -> sửa: tạo lại container KHÔNG dùng --privileged (privileged: false trong compose)"
else
    report "$ID" PASS "$TITLE" "$total container, tất cả Privileged=false"
fi
