#!/usr/bin/env bash
# CIS Docker Benchmark v1.9.0 - 1.1.2 (Manual, Level 1) - trang 19
# Ensure only trusted users are allowed to control Docker daemon
# Audit CIS:  getent group docker   -> chỉ người dùng tin cậy được là thành viên
# Bổ sung: liệt kê nhóm sudo/admin/wheel (cũng điều khiển được Docker qua sudo) và
#          quyền docker.sock.
# Kết luận cần CON NGƯỜI: "tin cậy" là quyết định của tổ chức, script không tự biết.
#   - Không đặt CIS_TRUSTED_USERS -> MANUAL, kèm danh sách tài khoản cần xem xét.
#   - Đặt CIS_TRUSTED_USERS="u1,u2" (danh sách người kiểm tra đã duyệt) ->
#     có tài khoản ngoài danh sách -> FAIL, ngược lại -> PASS.
set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib/common.sh"

ID="1.1.2"
TITLE="Chỉ người dùng tin cậy điều khiển được Docker daemon"

raw_sh "getent group docker"
raw_sh "getent group sudo admin wheel"
raw_sh "stat -c 'Owner=%U Group=%G Mode=%a File=%n' $CIS_DOCKER_SOCKET"

docker_m="$(group_members docker)" || docker_m="(không có nhóm docker)"
admin_m=""
for g in sudo admin wheel; do
    m="$(group_members "$g")" && [[ -n "$m" ]] && admin_m+="${admin_m:+,}$m"
done
admin_m="$(tr ',' '\n' <<<"$admin_m" | sed '/^$/d' | sort -u | paste -sd, -)"
sock="không có socket"
[[ -S "$CIS_DOCKER_SOCKET" ]] && sock="$(stat -L -c '%U:%G %a' "$CIS_DOCKER_SOCKET" 2>/dev/null)"

ev="nhóm docker: [${docker_m}]; nhóm sudo/admin/wheel: [${admin_m}]; docker.sock: ${sock}"

if [[ -z "${CIS_TRUSTED_USERS:-}" ]]; then
    report "$ID" MANUAL "$TITLE" "$ev -> người kiểm tra xác nhận từng tài khoản là tin cậy (hoặc chạy lại với CIS_TRUSTED_USERS=...)"
    exit
fi
untrusted=""
for u in $(tr ',' ' ' <<<"$docker_m,$admin_m"); do
    [[ "$u" == "(không" || -z "$u" ]] && continue
    [[ ",$CIS_TRUSTED_USERS," == *",$u,"* ]] || untrusted+="${untrusted:+,}$u"
done
untrusted="$(tr ',' '\n' <<<"$untrusted" | sed '/^$/d' | sort -u | paste -sd, -)"
if [[ -n "$untrusted" ]]; then
    report "$ID" FAIL "$TITLE" "$ev; ngoài danh sách tin cậy [$CIS_TRUSTED_USERS]: $untrusted -> sửa: gpasswd -d <user> docker (hoặc thu hồi sudo)"
else
    report "$ID" PASS "$TITLE" "$ev; mọi tài khoản đều thuộc danh sách tin cậy [$CIS_TRUSTED_USERS]"
fi
