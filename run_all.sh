#!/usr/bin/env bash
# =============================================================================
# run_all.sh — cisdock: chạy 20 tiêu chí AUTOMATED của CIS Docker Benchmark v1.9.0
#              (6 tiêu chí ban đầu của nhóm 3 + 14 tiêu chí bổ sung: 10 tiêu chí
#              audit nhóm 1.1 và 3.3, 3.4, 3.23, 3.24) rồi tổng hợp kết quả.
#              Tiêu chí Manual: xem audit_manual.sh
# Cách dùng:
#   sudo ./run_all.sh                    # chạy 20 tiêu chí Automated
#   sudo ./run_all.sh --group 1          # chỉ chạy một nhóm CIS (1 hoặc 3)
#   sudo ./run_all.sh -o ket-qua.log     # đồng thời lưu log làm bằng chứng
#   sudo ./run_all.sh --only 3.15,3.16   # chỉ chạy một số tiêu chí
#   ./run_all.sh --list                  # liệt kê tiêu chí và người phụ trách
# Exit code: 0 = không có FAIL ; 1 = có ít nhất 1 FAIL
# Quy ước từng check: PASS=0  FAIL=1  MANUAL=2  N/A=3
# =============================================================================
set -uo pipefail
BASE="$(dirname "$(readlink -f "$0")")"

# Mã CIS | người phụ trách | Level | nội dung
CHECKS=(
    "1.1.3|Bổ sung|L1|audit rule cho dockerd"
    "1.1.6|Bổ sung|L1|audit rule cho /etc/docker"
    "1.1.7|Bổ sung|L2|audit rule cho docker.service"
    "1.1.8|Bổ sung|L2|audit rule cho containerd.sock"
    "1.1.9|Bổ sung|L2|audit rule cho docker.sock"
    "1.1.11|Bổ sung|L2|audit rule cho daemon.json"
    "1.1.14|Bổ sung|L2|audit rule cho /usr/bin/containerd"
    "1.1.15|Bổ sung|L2|audit rule cho /usr/bin/containerd-shim"
    "1.1.17|Bổ sung|L2|audit rule cho /usr/bin/containerd-shim-runc-v2"
    "1.1.18|Bổ sung|L2|audit rule cho /usr/bin/runc"
    "3.1|Người 1|L1|docker.service owner root:root"
    "3.2|Người 1|L1|docker.service quyền <= 644"
    "3.3|Bổ sung|L1|docker.socket owner root:root"
    "3.4|Bổ sung|L1|docker.socket quyền <= 644"
    "3.5|Người 1|L1|/etc/docker owner root:root"
    "3.6|Người 2|L1|/etc/docker quyền <= 755"
    "3.15|Người 3|L1|docker.sock owner root:docker"
    "3.16|Người 3|L1|docker.sock quyền <= 660"
    "3.23|Bổ sung|L1|containerd.sock owner root:root"
    "3.24|Bổ sung|L1|containerd.sock quyền <= 660"
)

OUT=""; ONLY=""; GROUP=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        -o)     OUT="${2:?thiếu tên file log}"; shift ;;
        --only) ONLY=",${2:?thiếu danh sách mã},"; shift ;;
        --group) GROUP="${2:?thiếu số nhóm}"; shift ;;
        --list) for c in "${CHECKS[@]}"; do IFS='|' read -r id who lv t <<<"$c"
                    printf '%-7s %-8s %-3s %s\n' "$id" "$who" "$lv" "$t"; done; exit 0 ;;
        -h|--help) sed -n '3,16p' "$0"; exit 0 ;;
        *) echo "Tham số không hợp lệ: $1 (xem --help)"; exit 2 ;;
    esac
    shift
done

run_all() {
    local pass=0 fail=0 manual=0 na=0 c id
    echo "== cisdock | CIS Docker Benchmark v1.9.0 | tiêu chí AUTOMATED (${#CHECKS[@]}) =="
    echo "Host: $(hostname) | $(date '+%Y-%m-%d %H:%M:%S') | user: $(id -un)"
    command -v docker >/dev/null 2>&1 && echo "Docker: $(docker --version 2>/dev/null)"
    echo "-----------------------------------------------------------------"
    for c in "${CHECKS[@]}"; do
        id="${c%%|*}"
        [[ -n "$ONLY" && "$ONLY" != *",$id,"* ]] && continue
        [[ -n "$GROUP" && "${id%%.*}" != "$GROUP" ]] && continue
        bash "$BASE/checks/check_${id//./_}.sh"
        case $? in
            0) ((pass++)) ;; 1) ((fail++)) ;; 3) ((na++)) ;; *) ((manual++)) ;;
        esac
    done
    echo "-----------------------------------------------------------------"
    echo "Tổng kết: PASS=$pass  FAIL=$fail  MANUAL=$manual  N/A=$na"
    [[ $EUID -ne 0 ]] && echo "Gợi ý: chạy bằng sudo để tránh MANUAL do thiếu quyền."
    (( manual > 0 )) && echo "MANUAL ở nhóm 1.1: kiểm tra đã cài auditd và chạy bằng sudo (sudo apt install auditd)."
    echo "Tiêu chí Manual (14 + 5.32): sudo ./audit_manual.sh"
    (( fail == 0 ))
}

if [[ -n "$OUT" ]]; then
    NO_COLOR=1 run_all | tee "$OUT"; rc=${PIPESTATUS[0]}
    echo "Đã lưu log: $OUT"; exit "$rc"
else
    run_all
fi
