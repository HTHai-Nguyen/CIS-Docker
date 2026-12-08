#!/usr/bin/env bash
# =============================================================================
# audit_manual.sh — cisdock: thu thập bằng chứng cho các tiêu chí MANUAL của
#                   CIS Docker Benchmark v1.9.0 và đưa ra KẾT LUẬN ĐỀ XUẤT.
#   Script không thay đổi hệ thống. Kết luận cuối cùng do người kiểm tra xác nhận
#   trong file checklist_manual.md được sinh ra.
# Cách dùng:
#   sudo ./audit_manual.sh                         # lưu vào evidence/manual-<thời gian>/
#   sudo ./audit_manual.sh -o evidence/manual-lab  # chọn thư mục lưu
#   sudo ./audit_manual.sh --only 4.1,5.11         # chỉ chạy một số tiêu chí
#   sudo ./audit_manual.sh --no-save               # chỉ in ra màn hình
#   ./audit_manual.sh --list
# Biến môi trường hữu ích:
#   CIS_TRUSTED_USERS="duyvo,an"   danh sách tài khoản đã duyệt cho 1.1.2
#   CIS_NNP_IMAGE=alpine:3.20      xác minh runtime NoNewPrivs cho 2.15
# Đầu ra trong thư mục lưu:
#   summary.log            1 dòng / tiêu chí (giống màn hình)
#   raw/<mã>.txt           lệnh Audit nguyên văn của CIS + output thô
#   checklist_manual.md    bảng để người kiểm tra ký xác nhận
# Exit code: 0 = không có đề xuất FAIL ; 1 = có ít nhất 1 đề xuất FAIL
# =============================================================================
set -uo pipefail
BASE="$(dirname "$(readlink -f "$0")")"

# Mã | nhóm CIS | nội dung
MANUAL=(
    "1.1.1|1 Host|Phân vùng riêng cho dữ liệu Docker"
    "1.1.2|1 Host|Chỉ người dùng tin cậy điều khiển Docker daemon"
    "2.3|2 Daemon|Log level của daemon là info"
    "2.15|2 Daemon|Hạn chế container nhận thêm đặc quyền"
    "3.17|3 Files|daemon.json owner root:root"
    "3.18|3 Files|daemon.json quyền 644 hoặc chặt hơn"
    "4.1|4 Images|Container chạy bằng user không phải root"
    "5.5|5 Runtime|Không dùng privileged container"
    "5.11|5 Runtime|Giới hạn bộ nhớ container"
    "5.14|5 Runtime|Cổng bind vào interface cụ thể"
    "5.18|5 Runtime|Không cấp thiết bị host cho container"
    "5.22|5 Runtime|Không tắt seccomp mặc định"
    "5.25|5 Runtime|Container dùng cgroup mặc định"
    "5.27|5 Runtime|Container có health check"
    "5.32|5 Runtime (bổ sung)|Không mount docker.sock vào container"
)

OUT=""; ONLY=""; SAVE=1
while [[ $# -gt 0 ]]; do
    case "$1" in
        -o)        OUT="${2:?thiếu thư mục}"; shift ;;
        --only)    ONLY=",${2:?thiếu danh sách mã},"; shift ;;
        --no-save) SAVE=0 ;;
        --list)    for c in "${MANUAL[@]}"; do IFS='|' read -r id g t <<<"$c"
                       printf '%-6s %-22s %s\n' "$id" "$g" "$t"; done; exit 0 ;;
        -h|--help) sed -n '3,24p' "$0"; exit 0 ;;
        *) echo "Tham số không hợp lệ: $1 (xem --help)"; exit 2 ;;
    esac
    shift
done
(( SAVE )) && OUT="${OUT:-$BASE/evidence/manual-$(date +%Y%m%d-%H%M%S)}"
if (( SAVE )); then mkdir -p "$OUT/raw" || exit 2; fi

HOSTINFO="Host: $(hostname) | $(date '+%Y-%m-%d %H:%M:%S') | user: $(id -un)"
DOCKERV="$(docker --version 2>/dev/null || echo 'không có docker')"
ROWS=()

audit() {
    local pass=0 fail=0 manual=0 na=0 c id grp title line status rc
    echo "== cisdock | CIS Docker Benchmark v1.9.0 | tiêu chí MANUAL: KẾT LUẬN ĐỀ XUẤT =="
    echo "$HOSTINFO"
    echo "Docker: $DOCKERV"
    is_wsl_env && echo "Môi trường: WSL2 ($(uname -r))"
    echo "Kết luận dưới đây là đề xuất của script; người kiểm tra xác nhận trong checklist_manual.md"
    echo "-----------------------------------------------------------------"
    for c in "${MANUAL[@]}"; do
        IFS='|' read -r id grp title <<<"$c"
        [[ -n "$ONLY" && "$ONLY" != *",$id,"* ]] && continue
        if (( SAVE )); then
            export CIS_RAW_FILE="$OUT/raw/${id}.txt"
            { echo "# CIS Docker Benchmark v1.9.0 - $id: $title"; echo "# $HOSTINFO"; echo; } > "$CIS_RAW_FILE"
        fi
        line="$(bash "$BASE/manual/m_${id//./_}.sh")"; rc=$?
        printf '%s\n' "$line"
        (( SAVE )) && { echo "# KẾT LUẬN ĐỀ XUẤT"; printf '%s\n' "$line"; } >> "$CIS_RAW_FILE"
        case $rc in 0) ((pass++)); status=PASS ;; 1) ((fail++)); status=FAIL ;; 3) ((na++)); status=N/A ;; *) ((manual++)); status=MANUAL ;; esac
        ROWS+=("$id|$grp|$title|$status|${line#*evidence: }")
    done
    echo "-----------------------------------------------------------------"
    echo "Tổng kết (đề xuất): PASS=$pass  FAIL=$fail  MANUAL=$manual  N/A=$na"
    [[ $EUID -ne 0 ]] && echo "Gợi ý: chạy bằng sudo để đọc được socket, /proc và daemon.json."
    (( SAVE )) && write_checklist
    (( fail == 0 ))
}

is_wsl_env() { grep -qi microsoft /proc/version 2>/dev/null; }

write_checklist() {
    local f="$OUT/checklist_manual.md" r id grp title status ev
    {
        echo "# Checklist xác nhận tiêu chí Manual – CIS Docker Benchmark v1.9.0"
        echo
        echo "- $HOSTINFO"
        echo "- Docker: $DOCKERV"
        is_wsl_env && echo "- Môi trường: WSL2 ($(uname -r))"
        echo "- Bằng chứng thô: \`raw/<mã>.txt\` (lệnh Audit nguyên văn của CIS + output)"
        echo "- Người kiểm tra: ............................................  Ngày ký: ......../......../........"
        echo
        echo "Cột **Đề xuất** do \`audit_manual.sh\` sinh ra. Người kiểm tra đọc bằng chứng, đánh dấu **Kết luận cuối**, và ghi lý do nếu khác đề xuất."
        echo
        echo "| Mã | Nhóm | Tiêu chí | Đề xuất | Bằng chứng tóm tắt | Kết luận cuối | Ghi chú |"
        echo "|---|---|---|---|---|---|---|"
        for r in "${ROWS[@]}"; do
            IFS='|' read -r id grp title status ev <<<"$r"
            ev="${ev//|/\\|}"
            echo "| $id | $grp | $title | **$status** | $ev | ☐ PASS ☐ FAIL ☐ N/A | |"
        done
    } > "$f"
}

if (( SAVE )); then
    NO_COLOR=1 audit | tee "$OUT/summary.log"; rc=${PIPESTATUS[0]}
    echo "Đã lưu bằng chứng vào: $OUT"
    exit "$rc"
else
    audit
fi
