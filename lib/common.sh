#!/usr/bin/env bash
# =============================================================================
# lib/common.sh — Hàm dùng chung cho các check CIS Docker Benchmark v1.9.0
# Dùng chung cho cả nhóm: 3.x (quyền file/thư mục/socket) và 5.x (container).
#
# Quy ước kết quả & exit code (thống nhất cả nhóm):
#   PASS   = 0   cấu hình đạt
#   FAIL   = 1   cấu hình không đạt
#   MANUAL = 2   không tự kết luận được (thiếu quyền, thiếu công cụ...)
#   N/A    = 3   không áp dụng (file/đối tượng không tồn tại)
# =============================================================================

# Tránh source 2 lần
[[ -n "${_CIS_COMMON_LOADED:-}" ]] && return 0
_CIS_COMMON_LOADED=1

readonly RC_PASS=0
readonly RC_FAIL=1
readonly RC_MANUAL=2
readonly RC_NA=3

# Trạng thái khi file/thư mục cần kiểm tra không tồn tại.
# Nhóm có thể đổi thành MANUAL: export CIS_MISSING_STATUS=MANUAL
CIS_MISSING_STATUS="${CIS_MISSING_STATUS:-N/A}"

# Đường dẫn mặc định của các đối tượng cần kiểm tra. Ghi đè được bằng biến
# môi trường để kiểm thử trên file/socket tạm, KHÔNG đụng vào hệ thống thật.
CIS_ETC_DOCKER_DIR="${CIS_ETC_DOCKER_DIR:-/etc/docker}"
CIS_DAEMON_JSON="${CIS_DAEMON_JSON:-$CIS_ETC_DOCKER_DIR/daemon.json}"
CIS_DOCKER_SOCKET="${CIS_DOCKER_SOCKET:-/var/run/docker.sock}"
# Bổ sung cho nhóm 1.1.x (audit) và 3.3, 3.4, 3.23, 3.24
CIS_BIN_DIR="${CIS_BIN_DIR:-/usr/bin}"                       # nơi chứa dockerd, containerd, runc...
CIS_CONTAINERD_CONFIG="${CIS_CONTAINERD_CONFIG:-/etc/containerd/config.toml}"
CIS_AUDIT_RULES_DIR="${CIS_AUDIT_RULES_DIR:-/etc/audit/rules.d}"   # nơi khai báo rule lâu dài

# Tắt màu nếu không phải terminal hoặc đặt NO_COLOR
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
    _C_PASS=$'\e[32m'; _C_FAIL=$'\e[31m'; _C_MAN=$'\e[33m'; _C_NA=$'\e[36m'; _C_RST=$'\e[0m'
else
    _C_PASS=""; _C_FAIL=""; _C_MAN=""; _C_NA=""; _C_RST=""
fi

# -----------------------------------------------------------------------------
# report <id> <status> <title> <evidence>
#   In 1 dòng kết quả theo định dạng chung và trả về exit code tương ứng.
#   Định dạng:  [3.1] PASS   | <title> | evidence: <evidence>
# -----------------------------------------------------------------------------
report() {
    local id="$1" status="$2" title="$3" evidence="$4" color rc
    case "$status" in
        PASS)   color="$_C_PASS"; rc=$RC_PASS ;;
        FAIL)   color="$_C_FAIL"; rc=$RC_FAIL ;;
        MANUAL) color="$_C_MAN";  rc=$RC_MANUAL ;;
        N/A)    color="$_C_NA";   rc=$RC_NA ;;
        *)      color="$_C_MAN";  rc=$RC_MANUAL; status="MANUAL" ;;
    esac
    printf '[%s] %s%-6s%s | %s | evidence: %s%s\n' \
        "$id" "$color" "$status" "$_C_RST" "$title" "$evidence" "${CIS_EVIDENCE_NOTE:-}"
    return "$rc"
}

# -----------------------------------------------------------------------------
# find_unit_file <unit>
#   In ra đường dẫn unit file systemd (vd docker.service) theo đúng bước 1 của
#   CIS: systemctl show -p FragmentPath <unit>.
#   - Có thể ghi đè bằng biến môi trường (phục vụ test):
#       docker.service -> CIS_DOCKER_SERVICE_PATH
#       docker.socket  -> CIS_DOCKER_SOCKET_UNIT_PATH
#   - Nếu máy không có systemctl/systemd (WSL, container) thì dò các vị trí
#     mặc định (evidence sẽ có ghi chú, xem unit_lookup_note).
#   Return: 0 = tìm thấy; 1 = unit không có file; 2 = không xác định được.
# -----------------------------------------------------------------------------
find_unit_file() {
    local unit="$1" override="" path=""
    case "$unit" in
        docker.service) override="${CIS_DOCKER_SERVICE_PATH:-}" ;;
        docker.socket)  override="${CIS_DOCKER_SOCKET_UNIT_PATH:-}" ;;
    esac
    if [[ -n "$override" ]]; then
        printf '%s' "$override"
        [[ -e "$override" ]] && return 0 || return 1
    fi

    if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
        path="$(systemctl show -p FragmentPath "$unit" 2>/dev/null)"
        path="${path#FragmentPath=}"
        printf '%s' "$path"
        [[ -n "$path" && -e "$path" ]] && return 0 || return 1
    fi

    # Fallback khi không có systemd đang chạy
    local p
    for p in /etc/systemd/system/"$unit" /usr/lib/systemd/system/"$unit" \
             /lib/systemd/system/"$unit"; do
        if [[ -e "$p" ]]; then
            printf '%s' "$p"
            return 0
        fi
    done
    return 2
}

# -----------------------------------------------------------------------------
# unit_lookup_note — ghi chú cho evidence khi phải dò đường dẫn mặc định
# -----------------------------------------------------------------------------
unit_lookup_note() {
    if [[ -z "${CIS_DOCKER_SERVICE_PATH:-}" ]] && ! [[ -d /run/systemd/system ]]; then
        printf ' [ghi chú: không có systemd, dò đường dẫn mặc định]'
    fi
}

# -----------------------------------------------------------------------------
# get_owner <path>   -> in "user:group"   (stat -c %U:%G), lỗi -> return 1
# get_mode  <path>   -> in quyền dạng octal (stat -c %a), lỗi -> return 1
# -----------------------------------------------------------------------------
get_owner() { stat -L -c '%U:%G' -- "$1" 2>/dev/null; }
get_mode()  { stat -L -c '%a'    -- "$1" 2>/dev/null; }

# -----------------------------------------------------------------------------
# mode_within <mode> <max>
#   Đúng (return 0) nếu <mode> "bằng hoặc chặt hơn" <max>, tức là KHÔNG có bit
#   nào nằm ngoài <max>:  (mode & ~max) == 0
#   Ví dụ max=644: 644,640,600,444,400 -> đạt ; 664,646,655,611,755,4644 -> không đạt
#   (Lưu ý: KHÔNG so sánh số học "mode <= 644", vì 611 < 644 nhưng vẫn sai.)
# -----------------------------------------------------------------------------
mode_within() {
    local mode=$((8#$1)) max=$((8#$2))
    (( (mode & ~max & 8#7777) == 0 ))
}

# -----------------------------------------------------------------------------
# check_owner <id> <title> <path> <expected_owner>
#   Kiểm tra chủ sở hữu file/thư mục. Dùng cho 3.1, 3.3, 3.5, 3.15, 3.17...
# -----------------------------------------------------------------------------
check_owner() {
    local id="$1" title="$2" path="$3" expected="$4" owner
    if [[ ! -e "$path" ]]; then
        report "$id" "$CIS_MISSING_STATUS" "$title" "$path không tồn tại"; return
    fi
    if ! owner="$(get_owner "$path")"; then
        report "$id" MANUAL "$title" "không đọc được thông tin $path (thiếu quyền?)"; return
    fi
    if [[ "$owner" == "$expected" ]]; then
        report "$id" PASS "$title" "$path owner=$owner (yêu cầu $expected)"
    else
        report "$id" FAIL "$title" "$path owner=$owner (yêu cầu $expected) -> sửa: chown $expected $path"
    fi
}

# -----------------------------------------------------------------------------
# check_perm_max <id> <title> <path> <max_mode>
#   Kiểm tra quyền "bằng hoặc chặt hơn" max. Dùng cho 3.2, 3.4, 3.6, 3.16, 3.18...
# -----------------------------------------------------------------------------
check_perm_max() {
    local id="$1" title="$2" path="$3" max="$4" mode
    if [[ ! -e "$path" ]]; then
        report "$id" "$CIS_MISSING_STATUS" "$title" "$path không tồn tại"; return
    fi
    if ! mode="$(get_mode "$path")"; then
        report "$id" MANUAL "$title" "không đọc được thông tin $path (thiếu quyền?)"; return
    fi
    if mode_within "$mode" "$max"; then
        report "$id" PASS "$title" "$path mode=$mode (yêu cầu $max hoặc chặt hơn)"
    else
        report "$id" FAIL "$title" "$path mode=$mode (yêu cầu $max hoặc chặt hơn) -> sửa: chmod $max $path"
    fi
}

# -----------------------------------------------------------------------------
# list_containers
#   In ID của MỌI container (kể cả đã dừng – có thể start lại bất cứ lúc nào),
#   giống bước đầu lệnh Audit CIS: docker ps --quiet --all
#   Return: 0 = truy vấn được (có thể rỗng); 2 = không có docker / daemon lỗi
#           (khi lỗi, thông báo lỗi được in ra để đưa vào evidence)
# -----------------------------------------------------------------------------
list_containers() {
    local out
    command -v docker >/dev/null 2>&1 || { printf 'không tìm thấy lệnh docker'; return 2; }
    if ! out="$(docker ps --quiet --all 2>&1)"; then
        printf 'không truy vấn được Docker daemon (chưa chạy hoặc thiếu quyền): %s' "${out//$'\n'/ }"
        return 2
    fi
    printf '%s' "$out"
}

# -----------------------------------------------------------------------------
# join_lines <text>  -> nối nhiều dòng thành 1 dòng, ngăn cách bằng "; "
# -----------------------------------------------------------------------------
join_lines() { sed -e '/^[[:space:]]*$/d' -e 's/[[:space:]]*$//' <<<"$1" | paste -sd ';' - | sed 's/;/; /g'; }

# =============================================================================
# PHẦN DÙNG CHO CÁC TIÊU CHÍ MANUAL (manual/m_*.sh, audit_manual.sh)
# Kết quả của tiêu chí Manual là KẾT LUẬN ĐỀ XUẤT; người kiểm tra xác nhận
# trong checklist_manual.md. Cùng quy ước exit code PASS=0 FAIL=1 MANUAL=2 N/A=3.
# =============================================================================

# raw_sh "<lệnh>"
#   Chạy NGUYÊN VĂN lệnh Audit (qua bash -c) và ghi "$ lệnh" + output vào file
#   bằng chứng thô $CIS_RAW_FILE (audit_manual.sh đặt biến này). Không đặt thì bỏ qua.
raw_sh() {
    [[ -n "${CIS_RAW_FILE:-}" ]] || return 0
    { printf '$ %s\n' "$1"; bash -c "$1" 2>&1 | sed 's/^/    /'; echo; } >> "$CIS_RAW_FILE"
}
# raw_note "<text>"  -> ghi một dòng ghi chú vào file bằng chứng thô
raw_note() { [[ -n "${CIS_RAW_FILE:-}" ]] && printf '# %s\n' "$1" >> "$CIS_RAW_FILE"; return 0; }

# group_members <tên nhóm>
#   In danh sách thành viên (cách nhau dấu phẩy) gồm thành viên phụ (cột 4 của
#   /etc/group) và user có nhóm CHÍNH là nhóm đó (cột 4 của /etc/passwd).
#   Ghi đè nguồn bằng CIS_GROUP_FILE / CIS_PASSWD_FILE để kiểm thử.
#   Return 1 nếu nhóm không tồn tại.
group_members() {
    local g="$1" line gid extra
    if [[ -n "${CIS_GROUP_FILE:-}" ]]; then line="$(grep -E "^$g:" "$CIS_GROUP_FILE")"
    else line="$(getent group "$g")"; fi
    [[ -n "$line" ]] || return 1
    gid="$(cut -d: -f3 <<<"$line")"
    extra="$(awk -F: -v gid="$gid" '$4==gid {print $1}' "${CIS_PASSWD_FILE:-/etc/passwd}" | paste -sd, -)"
    printf '%s' "$(printf '%s,%s' "$(cut -d: -f4 <<<"$line")" "$extra" | tr ',' '\n' | sed '/^$/d' | sort -u | paste -sd, -)"
}

# dockerd_args
#   In dòng lệnh đang chạy của dockerd (để đọc tham số khởi động như CIS yêu cầu:
#   "ps -ef | grep dockerd"). Ghi đè bằng CIS_DOCKERD_ARGS (giá trị __none__ giả lập
#   dockerd không chạy, dùng cho kiểm thử). Return 1 nếu không thấy.
dockerd_args() {
    if [[ -n "${CIS_DOCKERD_ARGS:-}" ]]; then
        [[ "$CIS_DOCKERD_ARGS" == __none__ ]] && return 1
        printf '%s' "$CIS_DOCKERD_ARGS"; return 0
    fi
    local a; a="$(ps -eo args= 2>/dev/null | grep -E '^([^ ]*/)?dockerd( |$)' | head -n1)"
    [[ -n "$a" ]] || return 1
    printf '%s' "$a"
}

# json_value <file> <key>  -> giá trị (đã bỏ ngoặc kép) của "key" trong JSON phẳng
#   (daemon.json). Không dùng jq để không phụ thuộc thêm gói. Rỗng nếu không có.
json_value() {
    grep -oE "\"$2\"[[:space:]]*:[[:space:]]*(\"[^\"]*\"|true|false|[0-9]+)" "$1" 2>/dev/null \
        | head -n1 | sed -E 's/^[^:]*:[[:space:]]*//; s/^"//; s/"$//'
}

# container_rows
#   Đọc MỘT LẦN các thuộc tính của mọi container (docker ps -aq | docker inspect)
#   theo định dạng cố định, mỗi container 1 dòng, các trường ngăn bởi "|":
#   1 tên | 2 running | 3 pid | 4 user | 5 privileged | 6 memory | 7 ports(json)
#   8 devices(json) | 9 securityopt(json) | 10 cgroupparent | 11 health
#   Return: 0 ok (có thể rỗng) ; 2 docker lỗi (thông báo lỗi được in ra)
CONTAINER_FMT='{{.Name}}|{{.State.Running}}|{{.State.Pid}}|{{.Config.User}}|{{.HostConfig.Privileged}}|{{.HostConfig.Memory}}|{{json .NetworkSettings.Ports}}|{{json .HostConfig.Devices}}|{{json .HostConfig.SecurityOpt}}|{{.HostConfig.CgroupParent}}|{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}'
container_rows() {
    local ids out
    ids="$(list_containers)" || { printf '%s' "$ids"; return 2; }
    [[ -z "$ids" ]] && return 0
    # shellcheck disable=SC2086
    if ! out="$(docker inspect --format "$CONTAINER_FMT" $ids 2>&1)"; then
        printf 'docker inspect lỗi: %s' "${out//$'\n'/ }"; return 2
    fi
    printf '%s' "$out"
}

# is_wsl -> đúng nếu đang chạy trong WSL (để ghi chú giới hạn môi trường)
is_wsl() { grep -qi microsoft /proc/version 2>/dev/null; }

# =============================================================================
# PHẦN BỔ SUNG: AUDIT (1.1.3 – 1.1.18) VÀ CONTAINERD SOCKET (3.23, 3.24)
# =============================================================================

# containerd_socket -> in đường dẫn containerd.sock
#   Theo bước 1 của CIS 1.1.8: đọc "address" trong /etc/containerd/config.toml;
#   không có thì dùng mặc định /run/containerd/containerd.sock.
#   Ghi đè bằng CIS_CONTAINERD_SOCKET (để trống = không ghi đè).
containerd_socket() {
    if [[ -n "${CIS_CONTAINERD_SOCKET:-}" ]]; then printf '%s' "$CIS_CONTAINERD_SOCKET"; return 0; fi
    local a=""
    [[ -r "$CIS_CONTAINERD_CONFIG" ]] && a="$(grep -E '^[[:space:]]*address[[:space:]]*=.*containerd\.sock' \
        "$CIS_CONTAINERD_CONFIG" 2>/dev/null | head -n1 | sed -E 's/.*"([^"]+)".*/\1/')"
    printf '%s' "${a:-/run/containerd/containerd.sock}"
}

# audit_rules -> in danh sách audit rule đang nạp trong kernel (auditctl -l, đúng lệnh Audit CIS)
#   Ghi đè bằng CIS_AUDIT_RULES_FILE (file chứa output giả của auditctl -l, dùng để test).
#   Return 2 khi không đọc được: chưa cài auditd, thiếu quyền root, kernel không hỗ trợ audit.
audit_rules() {
    local out
    if [[ -n "${CIS_AUDIT_RULES_FILE:-}" ]]; then
        out="$(cat -- "$CIS_AUDIT_RULES_FILE" 2>&1)" || { printf 'không đọc được %s' "$CIS_AUDIT_RULES_FILE"; return 2; }
        printf '%s' "$out"; return 0
    fi
    command -v auditctl >/dev/null 2>&1 || { printf 'chưa có lệnh auditctl (cài: sudo apt install auditd)'; return 2; }
    if ! out="$(auditctl -l 2>&1)"; then printf 'auditctl -l lỗi: %s' "$(join_lines "$out")"; return 2; fi
    printf '%s' "$out"
}

# audit_rule_for <rules> <path> -> in dòng rule theo dõi ĐÚNG file/thư mục <path>
#   Nhận cả 2 dạng rule:  -w <path> ...   và   -a ... -F path=<path> / dir=<path>
#   So khớp TRỌN đường dẫn (sau khi giải symlink) thay vì grep chuỗi con như lệnh
#   Audit gốc: grep /usr/bin/containerd sẽ khớp nhầm rule của /usr/bin/containerd-shim.
audit_rule_for() {
    local rules="$1" want real line rp
    want="$2"; real="$(readlink -f -- "$want" 2>/dev/null || printf '%s' "$want")"
    while IFS= read -r line; do
        rp="$(sed -nE 's/.*(-w |path=|dir=)([^ ]+).*/\2/p' <<<"$line")"
        [[ -z "$rp" ]] && continue
        if [[ "$rp" == "$want" || "$rp" == "$real" || "$(readlink -f -- "$rp" 2>/dev/null)" == "$real" ]]; then
            printf '%s' "$line"; return 0
        fi
    done <<<"$rules"
    return 1
}

# check_audit_rule <id> <title> <path>
#   Dùng cho 1.1.3 – 1.1.18: đối tượng không tồn tại -> N/A (theo CIS: "not applicable");
#   không đọc được rule -> MANUAL; có rule -> PASS; không có -> FAIL kèm lệnh sửa.
check_audit_rule() {
    local id="$1" title="$2" path="$3" rules hit
    if [[ ! -e "$path" ]]; then
        report "$id" N/A "$title" "$path không tồn tại -> không áp dụng"; return
    fi
    if ! rules="$(audit_rules)"; then
        # Không đọc được rule đang nạp trong kernel -> không kết luận PASS.
        # Nếu rule đã được khai báo trong file thì ghi thêm vào evidence để người kiểm tra biết.
        local f decl=""
        for f in "$CIS_AUDIT_RULES_DIR"/*.rules; do
            [[ -r "$f" ]] || continue
            if audit_rule_for "$(cat -- "$f")" "$path" >/dev/null; then decl="$f"; break; fi
        done
        report "$id" MANUAL "$title" "không đọc được audit rule đang nạp: $rules${decl:+; rule đã khai báo trong $decl nhưng kernel chưa nạp được}"; return
    fi
    if hit="$(audit_rule_for "$rules" "$path")"; then
        report "$id" PASS "$title" "có audit rule cho $path: $hit"
    else
        report "$id" FAIL "$title" "chưa có audit rule cho $path -> sửa: thêm '-w $path -k docker' vào /etc/audit/rules.d/docker.rules rồi chạy augenrules --load"
    fi
}
