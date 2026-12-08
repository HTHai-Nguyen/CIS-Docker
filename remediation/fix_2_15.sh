#!/usr/bin/env bash
# =============================================================================
# remediation/fix_2_15.sh — Remediation CÓ KIỂM SOÁT cho CIS 2.15
#   (tiêu chí DUY NHẤT nhóm được phép sửa cấu hình).
#   1. Audit TRƯỚC (manual/m_2_15.sh)                -> log trước
#   2. Sao lưu daemon.json, thêm "no-new-privileges": true (GIỮ NGUYÊN cấu hình khác)
#   3. dockerd --validate ; lỗi -> tự khôi phục bản sao lưu, không restart
#   4. Restart Docker, xác minh NoNewPrivs: 1 trong container mới
#   5. Audit SAU                                      -> log sau
# Cách dùng:
#   sudo ./remediation/fix_2_15.sh [--yes] [-o thư-mục-log]
#   sudo ./remediation/fix_2_15.sh --rollback        # trả lại daemon.json trước khi sửa
# Biến: CIS_NNP_IMAGE (mặc định alpine:3.20) image để xác minh runtime
#       CIS_RESTART_CMD (mặc định "systemctl restart docker")
# Lưu ý: restart Docker sẽ khởi động lại các container đang chạy theo restart policy.
# =============================================================================
set -uo pipefail
BASE="$(dirname "$(readlink -f "$0")")/.."
source "$BASE/lib/common.sh"
YES=0; OUT=""; ROLLBACK=0
while [[ $# -gt 0 ]]; do
    case "$1" in --yes) YES=1 ;; -o) OUT="$2"; shift ;; --rollback) ROLLBACK=1 ;; esac; shift
done
[[ $EUID -eq 0 ]] || { echo "Cần chạy bằng sudo."; exit 2; }
JSON="$CIS_DAEMON_JSON"; BAK="$JSON.cis-backup"; MARK="$JSON.cis-created"
RESTART="${CIS_RESTART_CMD:-systemctl restart docker}"
export CIS_NNP_IMAGE="${CIS_NNP_IMAGE:-alpine:3.20}"
OUT="${OUT:-$BASE/evidence/remediation-2.15-$(date +%Y%m%d-%H%M%S)}"

wait_docker() { local _; for _ in $(seq 1 30); do docker info >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }

if (( ROLLBACK )); then
    if [[ -e "$MARK" ]]; then rm -f "$JSON" "$MARK"; echo "Đã xóa $JSON (file do script tạo ra)."
    elif [[ -e "$BAK" ]]; then mv -f "$BAK" "$JSON"; echo "Đã khôi phục $JSON từ $BAK."
    else echo "Không có bản sao lưu nào để khôi phục."; exit 2; fi
    bash -c "$RESTART" && wait_docker && echo "Docker đã khởi động lại."
    exit 0
fi

if (( ! YES )); then
    echo "Script sẽ thêm \"no-new-privileges\": true vào $JSON (có sao lưu) và RESTART Docker."
    read -rp "Tiếp tục? [y/N] " a; [[ "$a" =~ ^[yY]$ ]] || exit 0
fi
mkdir -p "$OUT"

step() { echo; echo "##### $* #####"; }
run() {
    step "BƯỚC 1: Audit TRƯỚC khi sửa"
    echo "\$ cat $JSON"; cat "$JSON" 2>/dev/null || echo "(chưa có $JSON)"
    CIS_RAW_FILE="" bash "$BASE/manual/m_2_15.sh"

    step "BƯỚC 2: Sao lưu và cập nhật $JSON"
    if [[ -e "$JSON" ]]; then cp -p "$JSON" "$BAK"; echo "Sao lưu: $BAK"
    else install -d -m 755 "$(dirname "$JSON")"; printf '{}\n' > "$JSON"; chown root:root "$JSON"; chmod 644 "$JSON"; touch "$MARK"
         echo "Chưa có $JSON -> tạo mới (root:root 644)"; fi
    if ! python3 - "$JSON" 2>/dev/null <<'PY'
import json, sys
p = sys.argv[1]
with open(p) as f:
    txt = f.read().strip() or "{}"
cfg = json.loads(txt)                      # JSON lỗi -> dừng, không ghi đè
cfg["no-new-privileges"] = True            # chỉ thêm/sửa đúng 1 khóa
with open(p, "w") as f:
    json.dump(cfg, f, indent=2); f.write("\n")
PY
    then echo "LỖI: $JSON không phải JSON hợp lệ -> dừng, không thay đổi gì."; rm -f "$BAK" "$MARK"; return 1; fi
    echo "\$ cat $JSON"; cat "$JSON"

    step "BƯỚC 3: Kiểm tra cấu hình trước khi restart"
    echo "\$ dockerd --validate --config-file=$JSON"
    if ! dockerd --validate --config-file="$JSON"; then
        echo "Cấu hình không hợp lệ -> khôi phục bản cũ, không restart."
        if [[ -e "$MARK" ]]; then rm -f "$JSON" "$MARK"; else mv -f "$BAK" "$JSON"; fi
        return 1
    fi

    step "BƯỚC 4: Restart Docker và xác minh runtime"
    echo "\$ $RESTART"; bash -c "$RESTART"
    wait_docker || { echo "Docker không khởi động lại được -> xem: journalctl -u docker -n 50; khôi phục: $0 --rollback"; return 1; }
    echo "\$ docker info --format '{{json .SecurityOptions}}'"; docker info --format '{{json .SecurityOptions}}'
    echo "\$ docker run --rm $CIS_NNP_IMAGE sh -c 'grep \"^NoNewPrivs:\" /proc/1/status'"
    docker run --rm "$CIS_NNP_IMAGE" sh -c 'grep "^NoNewPrivs:" /proc/1/status'

    step "BƯỚC 5: Audit SAU khi sửa"
    CIS_RAW_FILE="" bash "$BASE/manual/m_2_15.sh"
    echo
    echo "Hoàn tác (nếu cần): sudo $0 --rollback"
}
NO_COLOR=1 run 2>&1 | tee "$OUT/remediation-2.15.log"; rc=${PIPESTATUS[0]}
echo "Đã lưu log: $OUT/remediation-2.15.log"; exit "$rc"
