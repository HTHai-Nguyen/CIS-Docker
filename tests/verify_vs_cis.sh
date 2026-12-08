#!/usr/bin/env bash
# =============================================================================
# tests/verify_vs_cis.sh — CHỨNG MINH cisdock đúng trên hệ thống thật:
#   Chạy NGUYÊN VĂN lệnh Audit trong CIS Docker Benchmark v1.9.0 cho 24 tiêu chí
#   (20 Automated + 3.17, 3.18, 5.5, 5.32),
#   tự kết luận bằng cách KHÁC với cisdock (grep / find -perm), rồi so sánh.
# Cách dùng:  sudo ./tests/verify_vs_cis.sh [-o verify.log]
# =============================================================================
set -uo pipefail
BASE="$(dirname "$(readlink -f "$0")")/.."
OUT=""; [[ "${1:-}" == "-o" && -n "${2:-}" ]] && OUT="$2"
export NO_COLOR=1
ETC=/etc/docker; JSON=/etc/docker/daemon.json; SOCK=/var/run/docker.sock
# shellcheck source=../lib/common.sh
source "$BASE/lib/common.sh"; CSOCK="$(containerd_socket)"

status_of() { bash "$BASE/checks/check_${1//./_}.sh" 2>/dev/null | sed -E 's/^\[[^]]*\] ([A-Z/]+).*/\1/'; }

run() {
    local match=0 total=0 svc="" sk="" rules cis tool out note
    compare() {   # compare <id> <kết luận theo CIS> [ghi chú khi khác do cisdock chặt hơn]
        tool="$(status_of "$1")"; ((total++))
        if [[ "$2" == "$tool" ]]; then ((match++)); r="KHỚP"
        elif [[ -n "${3:-}" && "$tool" == FAIL ]]; then ((match++)); r="KHỚP ($3)"
        else r="KHÔNG KHỚP"; fi
        printf '    => Theo CIS: %-6s | cisdock: %-6s | %s\n\n' "$2" "$tool" "$r"
    }
    perm_rule() {   # perm_rule <id> <path> <max> <mask find>
        echo "[$1] \$ stat -c %a $2   (CIS: $3 hoặc chặt hơn)"
        echo "      kiểm độc lập: find $2 -maxdepth 0 -perm /$4   (in ra = có bit vượt $3)"
        if [[ ! -e "$2" ]]; then echo "    (không tồn tại)"; cis="N/A"
        else echo "    mode: $(stat -c %a "$2")"; out="$(find "$2" -maxdepth 0 -perm "/$4")"
             echo "    find: '${out}'"; [[ -z "$out" ]] && cis=PASS || cis=FAIL; fi
        compare "$1" "$cis"
    }
    owner_rule() {  # owner_rule <id> <path> <owner>
        echo "[$1] \$ stat -c %U:%G $2 | grep -v $3   (CIS: không được in gì)"
        if [[ ! -e "$2" ]]; then echo "    (không tồn tại)"; cis="N/A"
        else out="$(stat -c %U:%G "$2" | grep -v "$3")"
             echo "    output: '${out}'"; [[ -z "$out" ]] && cis=PASS || cis=FAIL; fi
        compare "$1" "$cis"
    }

    echo "== Đối chiếu lệnh Audit CIS v1.9.0 với cisdock | $(hostname) | $(date '+%F %T') =="
    echo
    if [[ -d /run/systemd/system ]]; then
        echo "[Bước 1 của 3.1/3.2] \$ systemctl show -p FragmentPath docker.service"
        svc="$(systemctl show -p FragmentPath docker.service 2>/dev/null)"; echo "    $svc"
        svc="${svc#FragmentPath=}"; echo
        if [[ -z "$svc" || ! -e "$svc" ]]; then svc="/khong-ton-tai/docker.service"; fi
        owner_rule 3.1 "$svc" root:root
        perm_rule  3.2 "$svc" 644 7133
        echo "[Bước 1 của 3.3/3.4] \$ systemctl show -p FragmentPath docker.socket"
        sk="$(systemctl show -p FragmentPath docker.socket 2>/dev/null)"; echo "    $sk"
        sk="${sk#FragmentPath=}"; echo
        if [[ -z "$sk" || ! -e "$sk" ]]; then sk="/khong-ton-tai/docker.socket"; fi
        owner_rule 3.3 "$sk" root:root
        perm_rule  3.4 "$sk" 644 7133
    else
        echo "[3.1/3.2] BỎ QUA: systemd không chạy -> không chạy được lệnh Audit của CIS"
        echo "          (dựng lab bằng: sudo ./lab/setup_lab.sh)"; echo
    fi
    owner_rule 3.5  "$ETC"  root:root
    perm_rule  3.6  "$ETC"  755 7022
    owner_rule 3.17 "$JSON" root:root
    perm_rule  3.18 "$JSON" 644 7133
    owner_rule 3.15 "$SOCK" root:docker
    perm_rule  3.16 "$SOCK" 660 7117
    owner_rule 3.23 "$CSOCK" root:root
    perm_rule  3.24 "$CSOCK" 660 7117

    if command -v auditctl >/dev/null 2>&1 && rules="$(auditctl -l 2>/dev/null)"; then
        aud() {   # aud <id> <đường dẫn thật> <chuỗi grep đúng như lệnh Audit CIS>
            echo "[$1] \$ auditctl -l | grep $3"
            if [[ -z "$2" || ! -e "$2" ]]; then echo "    ($2 không tồn tại)"; cis="N/A"
            else out="$(grep -- "$3" <<<"$rules")"; echo "    output: '$(paste -sd ';' - <<<"$out")'"
                 [[ -n "$out" ]] && cis=PASS || cis=FAIL; fi
            compare "$1" "$cis" "cisdock chặt hơn CIS: so khớp trọn đường dẫn, grep chuỗi con có thể khớp nhầm"
        }
        aud 1.1.3  /usr/bin/dockerd /usr/bin/dockerd
        aud 1.1.6  "$ETC" /etc/docker
        if [[ -n "$svc" ]]; then aud 1.1.7 "$svc" docker.service
        else echo "[1.1.7] BỎ QUA: systemd không chạy -> không có bước 1 của lệnh Audit CIS"; echo; fi
        aud 1.1.8  "$CSOCK" containerd.sock
        aud 1.1.9  "$SOCK" docker.sock
        aud 1.1.11 "$JSON" /etc/docker/daemon.json
        aud 1.1.14 /usr/bin/containerd /usr/bin/containerd
        aud 1.1.15 /usr/bin/containerd-shim /usr/bin/containerd-shim
        aud 1.1.17 /usr/bin/containerd-shim-runc-v2 /usr/bin/containerd-shim-runc-v2
        aud 1.1.18 /usr/bin/runc /usr/bin/runc
    else
        echo "[1.1.x] BỎ QUA: không chạy được auditctl -l (chưa cài auditd hoặc kernel không hỗ trợ)"; echo
    fi

    if ! command -v docker >/dev/null || ! docker info >/dev/null 2>&1; then
        echo "[5.5/5.32] BỎ QUA: Docker daemon không chạy"
    elif [[ -z "$(docker ps --quiet --all)" ]]; then
        echo "[5.5/5.32] không có container nào"; compare 5.5 N/A; compare 5.32 N/A
    else
        echo "[5.5] \$ docker ps --quiet --all | xargs docker inspect --format '{{ .Id }}: Privileged={{ .HostConfig.Privileged }}'"
        out="$(docker ps --quiet --all | xargs docker inspect --format '{{ .Id }}: Privileged={{ .HostConfig.Privileged }}')"
        sed 's/^\(.\{12\}\)[^:]*/    \1/' <<<"$out"
        grep -q 'Privileged=true' <<<"$out" && cis=FAIL || cis=PASS
        compare 5.5 "$cis"

        echo "[5.32] \$ docker ps --quiet --all | xargs docker inspect --format '{{ .Id }}: Volumes={{ .Mounts }}' | grep docker.sock"
        out="$(docker ps --quiet --all | xargs docker inspect --format '{{ .Id }}: Volumes={{ .Mounts }}' | grep docker.sock)"
        echo "    output: '$(cut -c1-12 <<<"$out" | paste -sd ' ' -)'"
        [[ -z "$out" ]] && cis=PASS || cis=FAIL
        note=""; [[ "$cis" == PASS ]] && note="cisdock chặt hơn CIS: bắt cả mount thư mục cha /, /var, /run"
        compare 5.32 "$cis" "$note"
    fi

    echo "Kết quả đối chiếu: $match/$total khớp"
    (( match == total ))
}

if [[ -n "$OUT" ]]; then run | tee "$OUT"; exit "${PIPESTATUS[0]}"; else run; fi
