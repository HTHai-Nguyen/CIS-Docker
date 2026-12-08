#!/usr/bin/env bash
# =============================================================================
# lab/setup_audit.sh — Dựng audit rule cho Docker trên MÁY LAB, phục vụ demo
#   các tiêu chí 1.1.3 – 1.1.18 chuyển từ FAIL sang PASS.
#   Ghi rule vào /etc/audit/rules.d/docker.rules (giữ được sau khi khởi động lại)
#   rồi nạp ngay bằng augenrules --load. Chỉ thêm rule cho đối tượng đang tồn tại.
# Cách dùng:
#   sudo ./lab/setup_audit.sh            # cài auditd (nếu thiếu), ghi và nạp rule
#   sudo ./lab/setup_audit.sh --remove   # xóa file rule, nạp lại (quay về FAIL)
# =============================================================================
set -uo pipefail
BASE="$(dirname "$(readlink -f "$0")")/.."
source "$BASE/lib/common.sh"
[[ $EUID -eq 0 ]] || { echo "Cần chạy bằng sudo."; exit 2; }
RULES=/etc/audit/rules.d/docker.rules

if [[ "${1:-}" == --remove ]]; then
    rm -f "$RULES"; echo "Đã xóa $RULES"
    augenrules --load >/dev/null 2>&1 || auditctl -D >/dev/null
    echo "\$ auditctl -l"; auditctl -l; exit 0
fi

if ! command -v auditctl >/dev/null 2>&1; then
    echo "==> Cài auditd"; apt-get update -q && apt-get install -y -q auditd || exit 1
fi
systemctl enable --now auditd >/dev/null 2>&1 || true

echo "==> Kiểm tra kernel có hỗ trợ audit: auditctl -s"
KERNEL_OK=1
if ! st="$(auditctl -s 2>&1)"; then KERNEL_OK=0; fi
printf '%s\n' "$st" | sed 's/^/    /'

svc="$(find_unit_file docker.service 2>/dev/null)" || svc=""
cands=( "$CIS_BIN_DIR/dockerd" "$CIS_ETC_DOCKER_DIR" "$svc" "$(containerd_socket)" "$CIS_DOCKER_SOCKET"
        "$CIS_DAEMON_JSON" "$CIS_BIN_DIR/containerd" "$CIS_BIN_DIR/containerd-shim"
        "$CIS_BIN_DIR/containerd-shim-runc-v2" "$CIS_BIN_DIR/runc" )

echo "==> Ghi $RULES"
{
    echo "## cisdock – audit rule cho Docker theo CIS Docker Benchmark v1.9.0 (1.1.3 – 1.1.18)"
    for p in "${cands[@]}"; do
        if [[ -n "$p" && -e "$p" ]]; then echo "-w $p -p rwxa -k docker"
        else echo "## bỏ qua (không tồn tại): ${p:-docker.service}"; fi
    done
} > "$RULES"
chmod 640 "$RULES"
cat "$RULES"

if (( ! KERNEL_OK )); then
    echo
    echo "KERNEL KHÔNG HỖ TRỢ AUDIT (lỗi ở trên). Kernel WSL2 mặc định của Microsoft thường"
    echo "không bật CONFIG_AUDIT, nên không nạp được rule. Kiểm tra: zcat /proc/config.gz | grep CONFIG_AUDIT"
    echo "File rule vẫn được giữ ở $RULES làm bằng chứng cấu hình; các tiêu chí 1.1.x sẽ là MANUAL"
    echo "kèm ghi chú 'rule đã khai báo nhưng kernel chưa nạp được' -> ghi là giới hạn môi trường."
    exit 1
fi

echo "==> Nạp rule: augenrules --load"
if ! out="$(augenrules --load 2>&1)"; then
    printf '%s\n' "$out" | sed 's/^/    /'
    echo "Không nạp được rule (lỗi ở trên)."
    exit 1
fi
echo "\$ auditctl -l"; auditctl -l
