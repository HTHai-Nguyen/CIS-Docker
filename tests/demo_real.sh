#!/usr/bin/env bash
# =============================================================================
# tests/demo_real.sh — DEMO trên HỆ THỐNG THẬT cho 10 tiêu chí có check tự động
#   (6 Automated + 3.17, 3.18, 5.5, 5.32):
#   BƯỚC 1 hiện trạng (PASS) -> BƯỚC 2 tạo cấu hình KHÔNG an toàn (FAIL)
#   -> BƯỚC 3 khôi phục -> chạy lại (PASS)
# CHỈ chạy trên máy ảo / máy lab (nên snapshot trước).
# Script ghi lại owner/mode gốc và LUÔN khôi phục khi kết thúc (kể cả Ctrl+C).
# Container thử (privileged, mount docker.sock) chỉ được TẠO (docker create),
# không chạy, và bị xóa khi khôi phục.
# Cách dùng:  sudo ./tests/demo_real.sh [--yes] [-o demo.log]
#             DEMO_IMAGE=alpine:3.20 (mặc định) – image dùng cho container thử
# =============================================================================
set -uo pipefail
BASE="$(dirname "$(readlink -f "$0")")/.."
source "$BASE/lib/common.sh"
YES=0; OUT=""
while [[ $# -gt 0 ]]; do
    case "$1" in --yes) YES=1 ;; -o) OUT="$2"; shift ;; esac; shift
done
[[ $EUID -eq 0 ]] || { echo "Cần chạy bằng sudo."; exit 2; }

IMG="${DEMO_IMAGE:-alpine:3.20}"
SVC="$(find_unit_file docker.service 2>/dev/null)" || SVC=""
DIR="$CIS_ETC_DOCKER_DIR"; JSON="$CIS_DAEMON_JSON"; SOCK="$CIS_DOCKER_SOCKET"
BAD="nobody:$(id -gn nobody)"
C_PRIV="cis-demo-priv"; C_SOCK="cis-demo-sock"

[[ -d "$DIR" ]]  || { echo "Không có $DIR – hãy dựng lab trước (sudo ./lab/setup_lab.sh)"; exit 2; }
[[ -S "$SOCK" ]] || { echo "Không có $SOCK – Docker daemon chưa chạy"; exit 2; }

if (( ! YES )); then
    echo "Script sẽ TẠM THỜI đổi owner/quyền của:"
    echo "  ${SVC:-<không có docker.service>}, $DIR, $JSON, $SOCK"
    echo "và tạo 2 container thử ($C_PRIV, $C_SOCK), sau đó khôi phục toàn bộ."
    read -rp "Tiếp tục? [y/N] " a; [[ "$a" =~ ^[yY]$ ]] || exit 0
fi

# ---- Ghi lại hiện trạng gốc ----
JSON_CREATED=0
if [[ ! -e "$JSON" ]]; then printf '{}\n' > "$JSON"; chown root:root "$JSON"; chmod 644 "$JSON"; JSON_CREATED=1; fi
declare -A OWN MODE
for p in $SVC "$DIR" "$JSON" "$SOCK"; do OWN[$p]="$(stat -c '%U:%G' "$p")"; MODE[$p]="$(stat -c '%a' "$p")"; done

restore() {
    local p
    for p in "${!OWN[@]}"; do [[ -e "$p" ]] && { chown "${OWN[$p]}" "$p"; chmod "${MODE[$p]}" "$p"; }; done
    (( JSON_CREATED )) && rm -f "$JSON"
    docker rm -f "$C_PRIV" "$C_SOCK" >/dev/null 2>&1 || true
    [[ -n "$SVC" ]] && command -v systemctl >/dev/null && systemctl daemon-reload 2>/dev/null || true
}
trap restore EXIT INT TERM

check_all() {
    bash "$BASE/run_all.sh"
    echo "--- Manual có check tự động (audit_manual.sh --only 3.17,3.18,5.5,5.32) ---"
    bash "$BASE/audit_manual.sh" --no-save --only 3.17,3.18,5.5,5.32 | grep -E '^\[|^Tổng'
}

show() {
    local p
    for p in $SVC "$DIR" "$JSON" "$SOCK"; do
        [[ -e "$p" ]] && stat -c '    %U:%G %a %n' "$p" || echo "    (không tồn tại) $p"
    done
    docker ps -a --format '{{.Names}}' | while read -r n; do
        echo "    container $n $(docker inspect --format 'Privileged={{.HostConfig.Privileged}} Mounts={{range .Mounts}}{{.Source}}:{{.Destination}} {{end}}' "$n")"
    done
}

demo() {
    echo "##### BƯỚC 1: Hiện trạng ban đầu #####"
    (( JSON_CREATED )) && echo "(chưa có $JSON -> tạo tạm file {} để demo 3.17/3.18, sẽ xóa khi khôi phục)"
    show; check_all; echo

    echo "##### BƯỚC 2: Tạo cấu hình KHÔNG an toàn #####"
    if [[ -n "$SVC" ]]; then
        echo "\$ chown $BAD $SVC; chmod 664 $SVC";  chown "$BAD" "$SVC"; chmod 664 "$SVC"; fi
    echo "\$ chown $BAD $DIR; chmod 775 $DIR";     chown "$BAD" "$DIR"; chmod 775 "$DIR"
    echo "\$ chown $BAD $JSON; chmod 666 $JSON";   chown "$BAD" "$JSON"; chmod 666 "$JSON"
    echo "\$ chown root:root $SOCK; chmod 666 $SOCK"; chown root:root "$SOCK"; chmod 666 "$SOCK"
    if docker image inspect "$IMG" >/dev/null 2>&1 || docker pull -q "$IMG" >/dev/null 2>&1; then
        echo "\$ docker create --name $C_PRIV --privileged $IMG"
        docker create --name "$C_PRIV" --privileged "$IMG" sleep 1 >/dev/null || echo "  (tạo container lỗi)"
        echo "\$ docker create --name $C_SOCK -v $SOCK:/var/run/docker.sock $IMG"
        docker create --name "$C_SOCK" -v "$SOCK:/var/run/docker.sock" "$IMG" sleep 1 >/dev/null || echo "  (tạo container lỗi)"
    else
        echo "(không có image $IMG và không pull được -> bỏ qua phần container của 5.5/5.32)"
    fi
    show; check_all; echo

    echo "##### BƯỚC 3: Khôi phục (remediation) #####"
    restore; trap - EXIT INT TERM
    echo "\$ (khôi phục owner/quyền gốc; docker rm -f $C_PRIV $C_SOCK)"
    show; check_all
}

if [[ -n "$OUT" ]]; then NO_COLOR=1 demo | tee "$OUT"; echo "Đã lưu log: $OUT"; else demo; fi
