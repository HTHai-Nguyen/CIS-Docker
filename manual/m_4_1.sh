#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 4.1 (Manual, Level 1) - trang 147
# Ensure that a user for the container has been created
# Audit CIS:  docker ps --quiet | xargs --max-args=1 -I{} docker exec {} cat /proc/1/status
#               | grep '^Uid:' | awk '{print $3}'   -> UID hiệu lực, 0 = chạy bằng root
# Cách đọc: lấy PID của tiến trình chính (State.Pid) và đọc /proc/<pid>/status ngay
#   trên host -> chạy được cả với image không có lệnh cat (distroless).
#   Không đọc được thì thử docker exec như CIS.
# Đề xuất: có container đang chạy với UID hiệu lực 0 -> FAIL.
# Lưu ý CIS: một số dịch vụ khởi động bằng root rồi mới hạ quyền -> người kiểm tra xem lại.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="4.1"
TITLE="Container chạy bằng user không phải root"

raw_sh "docker ps --quiet | xargs -r -I{} docker exec {} cat /proc/1/status | grep '^Uid:' | awk '{print \$3}'"
rows="$(container_rows)"; rc=$?
(( rc == 0 )) || { report "$ID" MANUAL "$TITLE" "$rows"; exit; }
[[ -z "$rows" ]] && { report "$ID" N/A "$TITLE" "không có container nào trên host"; exit; }
running="$(awk -F'|' '$2=="true"' <<<"$rows")"
[[ -z "$running" ]] && { report "$ID" N/A "$TITLE" "không có container ĐANG CHẠY (lệnh Audit CIS chỉ xét container đang chạy)"; exit; }

root_list=""; ok_list=""; unk=""; nroot=0
while IFS='|' read -r name _ pid user _; do
    name="${name#/}"; uid=""
    [[ -r "/proc/$pid/status" ]] && uid="$(awk '/^Uid:/ {print $3}' "/proc/$pid/status")"
    [[ -z "$uid" ]] && uid="$(docker exec "$name" cat /proc/1/status 2>/dev/null | awk '/^Uid:/ {print $3}')"
    raw_note "$name: PID=$pid User='$user' UID hiệu lực=${uid:-?}"
    if [[ -z "$uid" ]]; then unk+="${unk:+, }$name"
    elif [[ "$uid" == 0 ]]; then nroot=$((nroot+1)); root_list+="${root_list:+, }$name(uid=0, User='${user}')"
    else ok_list+="${ok_list:+, }$name(uid=$uid)"; fi
done <<<"$running"
total="$(grep -c . <<<"$running")"

if [[ -n "$root_list" ]]; then
    report "$ID" FAIL "$TITLE" "$nroot/$total container đang chạy bằng root: $root_list${unk:+; không đọc được: $unk} -> sửa: thêm USER <tên> vào Dockerfile hoặc chạy với --user"
elif [[ -n "$unk" ]]; then
    report "$ID" MANUAL "$TITLE" "không đọc được UID của: $unk${ok_list:+; không phải root: $ok_list}"
else
    report "$ID" PASS "$TITLE" "$total container đang chạy, không cái nào chạy bằng root: $ok_list"
fi
