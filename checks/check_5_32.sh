#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 5.32 (Manual, Level 1) - trang 235
# Ensure that the Docker socket is not mounted inside any containers
# Audit CIS:  docker ps --quiet --all | xargs docker inspect \
#               --format '{{ .Id }}: Volumes={{ .Mounts }}' | grep docker.sock
# Mở rộng so với CIS (theo bản của Người 4): mount THƯ MỤC CHA chứa socket
# (/, /var, /run, /var/run, /run/user/<uid>) cũng làm lộ docker.sock -> FAIL.
# Không có container -> N/A.
# Phụ trách: Người 4 (hợp nhất vào cisdock bởi Người 1)
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="5.32"
TITLE="Không mount Docker socket vào container"

ids="$(list_containers)" || { report "$ID" MANUAL "$TITLE" "$ids"; exit; }
[[ -z "$ids" ]] && { report "$ID" N/A "$TITLE" "không có container nào trên host"; exit; }

# Mỗi dòng: <tên container> <nguồn trên host>=><đích trong container>  (1 dòng / mount)
fmt='{{$n := .Name}}{{range .Mounts}}{{$n}} {{.Source}}=>{{.Destination}}{{"\n"}}{{end}}'
# shellcheck disable=SC2086
if ! mounts="$(docker inspect --format "$fmt" $ids 2>&1)"; then
    report "$ID" MANUAL "$TITLE" "docker inspect lỗi: $(join_lines "$mounts")"; exit
fi

total="$(grep -c . <<<"$ids")"
bad=""
while read -r name rest; do
    [[ -z "$name" ]] && continue
    src="${rest%%=>*}"; dst="${rest#*=>}"
    if [[ "$src" == *docker.sock* || "$dst" == *docker.sock* ]]; then
        bad+="$name $src:$dst (mount trực tiếp docker.sock)"$'\n'
    elif [[ "$src" =~ ^(/|/var|/run|/var/run|/run/user/[0-9]+)/?$ ]]; then
        bad+="$name $src:$dst (mount thư mục cha chứa docker.sock)"$'\n'
    fi
done <<<"$mounts"

if [[ -n "$bad" ]]; then
    report "$ID" FAIL "$TITLE" "$(grep -c . <<<"$bad") mount vi phạm / $total container: $(join_lines "$bad") -> sửa: bỏ volume chứa docker.sock khỏi container"
else
    report "$ID" PASS "$TITLE" "$total container, không container nào mount docker.sock hoặc thư mục cha của nó"
fi
