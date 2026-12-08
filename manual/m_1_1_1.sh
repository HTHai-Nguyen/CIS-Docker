#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.1 (Manual, Level 1) - trang 17
# Ensure a separate partition for containers has been created
# Audit CIS:  grep '/var/lib/docker\s' /proc/mounts
#             mountpoint -- "$(docker info -f '{{ .DockerRootDir }}')"
# Đề xuất: DockerRootDir là mountpoint VÀ khác filesystem với thư mục cha -> PASS ;
#          không phải mountpoint -> FAIL ;
#          là mountpoint nhưng cùng filesystem với thư mục cha (bind mount, vd. WSL2
#          gắn lại /dev/sdX của chính distro) -> FAIL: mountpoint đúng nhưng không phải
#          phân vùng riêng, container đầy ổ vẫn làm đầy ổ hệ thống.
# Trên WSL2 mọi thư mục nằm trên một ổ ảo ext4.vhdx -> ghi chú giới hạn môi trường.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.1"
TITLE="Docker data directory nằm trên phân vùng riêng"

command -v docker >/dev/null 2>&1 || { report "$ID" MANUAL "$TITLE" "không tìm thấy lệnh docker"; exit; }
if ! root="$(docker info -f '{{ .DockerRootDir }}' 2>&1)" || [[ -z "$root" ]]; then
    report "$ID" MANUAL "$TITLE" "không lấy được DockerRootDir: $(join_lines "$root")"; exit
fi
raw_sh "docker info -f '{{ .DockerRootDir }}'"
raw_sh "grep '$root\\s' /proc/mounts"
raw_sh "mountpoint -- '$root'"
raw_sh "df -h --output=source,fstype,size,target '$root'"
raw_sh "findmnt -no SOURCE,TARGET,FSTYPE / '$root'"
raw_sh "stat -c 'dev=%d  %n' '$(dirname "$root")' '$root'"

note=""; is_wsl && note=" [WSL2: toàn bộ distro nằm trên một ổ ảo ext4.vhdx, không tạo phân vùng riêng được -> nêu là giới hạn môi trường]"
[[ -d "$root" ]] || { report "$ID" MANUAL "$TITLE" "DockerRootDir=$root không tồn tại trên host"; exit; }
if mountpoint -q -- "$root"; then
    src="$(df --output=source "$root" | tail -n1)"
    parent="$(dirname "$root")"
    dev_root="$(stat -c %d "$root" 2>/dev/null)"; dev_parent="$(stat -c %d "$parent" 2>/dev/null)"
    if [[ -n "$dev_root" && "$dev_root" == "$dev_parent" ]]; then
        report "$ID" FAIL "$TITLE" "DockerRootDir=$root là mountpoint nhưng CÙNG filesystem với $parent (dev=$dev_root, $src) -> bind mount, không phải phân vùng riêng$note"
    else
        report "$ID" PASS "$TITLE" "DockerRootDir=$root là mountpoint riêng (thiết bị $src, dev=$dev_root khác $parent dev=$dev_parent)"
    fi
else
    on="$(df --output=target "$root" | tail -n1)"; src="$(df --output=source "$root" | tail -n1)"
    report "$ID" FAIL "$TITLE" "DockerRootDir=$root KHÔNG phải mountpoint, nằm chung phân vùng '$on' ($src) -> sửa: tạo phân vùng/LVM riêng cho $root$note"
fi
