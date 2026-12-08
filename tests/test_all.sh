#!/usr/bin/env bash
# =============================================================================
# tests/test_all.sh — Kiểm thử tự động AN TOÀN (sandbox) cho mọi check của cisdock:
#   20 tiêu chí Automated (checks/) và 15 tiêu chí Manual (manual/, gồm 5.32).
#   - 1.1.x: audit rule đọc từ file giả (CIS_AUDIT_RULES_FILE) thay cho auditctl -l.
#   - 3.x: tạo file/thư mục/socket giả trong thư mục tạm, trỏ check vào đó
#          bằng biến môi trường (CIS_DOCKER_SERVICE_PATH, CIS_ETC_DOCKER_DIR,
#          CIS_DAEMON_JSON, CIS_DOCKER_SOCKET).
#   - 5.x: dùng lệnh docker GIẢ LẬP (tests/fixtures/fake_docker) với danh sách
#          container mẫu, không cần Docker daemon.
#   KHÔNG đụng vào hệ thống thật. Mỗi tiêu chí có cả ca PASS và ca FAIL.
# Cần root (để chown):  sudo ./tests/test_all.sh
# =============================================================================
set -uo pipefail
BASE="$(dirname "$(readlink -f "$0")")/.."
[[ $EUID -eq 0 ]] || {
  echo "Cần chạy bằng sudo (để chown file thử)."
  exit 2
}
command -v python3 >/dev/null || {
  echo "Cần python3 để tạo Unix socket thử."
  exit 2
}

SB="$(mktemp -d /tmp/cis-test.XXXX)"
trap 'rm -rf "$SB"' EXIT
SVC="$SB/docker.service"
DIR="$SB/etc-docker"
JSON="$DIR/daemon.json"
SOCK="$SB/docker.sock"
SOCKUNIT="$SB/docker.socket"
BIN="$SB/usrbin"
RULES="$SB/audit.rules"
CSOCK="$SB/run-containerd/containerd.sock"
NOGRP="$(id -gn nobody)"
OTHER="nobody:$NOGRP"
getent group docker >/dev/null || groupadd -r docker # 3.15 cần nhóm docker
mkdir -p "$SB/bin"
ln -s "$BASE/tests/fixtures/fake_docker" "$SB/bin/docker"
export NO_COLOR=1
unset CIS_NNP_IMAGE CIS_TRUSTED_USERS CIS_RAW_FILE CIS_MISSING_STATUS # không để môi trường ngoài ảnh hưởng kết quả

total=0
ok=0
# expect <mô tả> <mã tiêu chí> <status kỳ vọng> [biến=giá trị ...]
#   KIND=check (mặc định) chạy checks/check_<mã>.sh ; KIND=manual chạy manual/m_<mã>.sh
KIND=check
expect() {
  local desc="$1" id="$2" want="$3" out got script
  shift 3
  if [[ "$KIND" == manual ]]; then
    script="$BASE/manual/m_${id//./_}.sh"
  else script="$BASE/checks/check_${id//./_}.sh"; fi
  out="$(env CIS_DOCKER_SERVICE_PATH="$SVC" CIS_ETC_DOCKER_DIR="$DIR" \
    CIS_DAEMON_JSON="$JSON" CIS_DOCKER_SOCKET="$SOCK" \
    CIS_DOCKER_SOCKET_UNIT_PATH="$SOCKUNIT" CIS_BIN_DIR="$BIN" CIS_AUDIT_RULES_FILE="$RULES" \
    CIS_CONTAINERD_SOCKET="$CSOCK" CIS_CONTAINERD_CONFIG="$SB/config.toml" \
    PATH="$SB/bin:$PATH" FAKE_CONTAINERS="$SB/containers" "$@" \
    CIS_GROUP_FILE="$SB/group" CIS_PASSWD_FILE="$SB/passwd" \
    CIS_DOCKERD_ARGS="${DARGS:-/usr/bin/dockerd -H fd:// --containerd=/run/containerd/containerd.sock}" \
    bash "$script" 2>/dev/null)"
  got="$(sed -E 's/^\[[^]]*\] ([A-Z/]+).*/\1/' <<<"$out")"
  ((total++))
  if [[ "$got" == "$want" ]]; then
    ((ok++))
    printf 'OK   '
  else printf 'SAI  '; fi
  printf '%-44s kỳ vọng=%-6s thực tế=%-6s\n      %s\n' "$desc" "$want" "$got" "$out"
}
mksock() {
  rm -f "${1:-$SOCK}"
  python3 -c 'import socket,sys; socket.socket(socket.AF_UNIX).bind(sys.argv[1])' "${1:-$SOCK}"
}
reset() {
  rm -rf "$SVC" "$DIR" "$SOCK"
  touch "$SVC"
  mkdir "$DIR"
  printf '{}\n' >"$JSON"
  mksock
  chown root:root "$SVC" "$DIR" "$JSON"
  chown root:docker "$SOCK"
  chmod 644 "$SVC" "$JSON"
  chmod 755 "$DIR"
  chmod 660 "$SOCK"
}
# containers "id|tên|privileged|mounts" ...  (dạng rút gọn cho 5.5/5.32, các trường khác mặc định an toàn)
containers() {
  local r
  : >"$SB/containers"
  for r in "$@"; do
    IFS='|' read -r i n p m <<<"$r"
    printf '%s|%s|true|%s||%s|268435456|{}|[]|null||healthy|%s\n' "$i" "$n" "$$" "$p" "$m" >>"$SB/containers"
  done
}
# crow <id> <tên> <running> <pid> <user> <mem> <ports> <devices> <secopt> <cgroupparent> <health>
crow() { printf '%s|%s|%s|%s|%s|false|%s|%s|%s|%s|%s|%s|\n' "$@" >>"$SB/containers"; }

echo "== TC01 Cấu hình mặc định (đúng chuẩn) -> PASS cả 8 tiêu chí 3.x =="
reset
for id in 3.1 3.2 3.5 3.6 3.17 3.18 3.15 3.16; do expect "TC01 mặc định ($id)" "$id" PASS; done

echo "== TC02 Sai chủ sở hữu -> FAIL =="
reset
chown "$OTHER" "$SVC"
expect "TC02a docker.service $OTHER" 3.1 FAIL
reset
chown "root:$NOGRP" "$SVC"
expect "TC02b docker.service sai group" 3.1 FAIL
reset
chown "$OTHER" "$DIR"
expect "TC02c /etc/docker $OTHER" 3.5 FAIL
reset
chown "$OTHER" "$JSON"
expect "TC02d daemon.json $OTHER" 3.17 FAIL
reset
chown "root:$NOGRP" "$JSON"
expect "TC02e daemon.json sai group" 3.17 FAIL
reset
chown root:root "$SOCK"
expect "TC02f docker.sock root:root" 3.15 FAIL
reset
chown "nobody:docker" "$SOCK"
expect "TC02g docker.sock nobody:docker" 3.15 FAIL

echo "== TC03 Quyền chặt hơn mức tối đa -> PASS =="
for m in 600 640 444 400; do
  reset
  chmod "$m" "$SVC"
  expect "TC03 docker.service $m" 3.2 PASS
done
for m in 750 700 555; do
  reset
  chmod "$m" "$DIR"
  expect "TC03 /etc/docker $m" 3.6 PASS
done
for m in 600 640 400; do
  reset
  chmod "$m" "$JSON"
  expect "TC03 daemon.json $m" 3.18 PASS
done
for m in 600 640 440; do
  reset
  chmod "$m" "$SOCK"
  expect "TC03 docker.sock $m" 3.16 PASS
done

echo "== TC04 Quyền lỏng hơn -> FAIL (gồm các mode NHỎ HƠN về số nhưng vẫn sai) =="
for m in 664 646 755 611 4644 777; do
  reset
  chmod "$m" "$SVC"
  expect "TC04 docker.service $m" 3.2 FAIL
done
for m in 775 757 777 557 575 1755; do
  reset
  chmod "$m" "$DIR"
  expect "TC04 /etc/docker $m" 3.6 FAIL
done
for m in 664 666 446 466 4644; do
  reset
  chmod "$m" "$JSON"
  expect "TC04 daemon.json $m" 3.18 FAIL
done
for m in 666 670 606 664 2660; do
  reset
  chmod "$m" "$SOCK"
  expect "TC04 docker.sock $m" 3.16 FAIL
done

echo "== TC05 Đối tượng không tồn tại -> N/A (không bao giờ PASS) =="
reset
rm -f "$SVC"
expect "TC05a không có docker.service" 3.1 N/A
expect "TC05b không có docker.service" 3.2 N/A
reset
rm -rf "$DIR"
expect "TC05c không có /etc/docker" 3.5 N/A
expect "TC05d không có /etc/docker" 3.6 N/A
expect "TC05e không có /etc/docker (MANUAL)" 3.6 MANUAL CIS_MISSING_STATUS=MANUAL
reset
rm -f "$JSON"
expect "TC05f không có daemon.json" 3.17 N/A
expect "TC05g không có daemon.json" 3.18 N/A
reset
rm -f "$SOCK"
expect "TC05h không có docker.sock" 3.15 N/A
expect "TC05i không có docker.sock" 3.16 N/A

echo "== TC06 Sai loại đối tượng =="
reset
rm -rf "$DIR"
touch "$DIR"
expect "TC06a /etc/docker là file" 3.5 FAIL
expect "TC06b /etc/docker là file" 3.6 FAIL
reset
rm -f "$SOCK"
touch "$SOCK"
expect "TC06c docker.sock là file thường" 3.15 MANUAL
expect "TC06d docker.sock là file thường" 3.16 MANUAL

echo "== TC07 Container (docker giả lập) =="
containers "c1|web|false|/srv/www:/usr/share/nginx/html" "c2|db|false|/var/lib/docker/volumes/db/_data:/var/lib/mysql"
expect "TC07a container an toàn" 5.5 PASS
expect "TC07b container an toàn" 5.32 PASS
containers "c1|web|false|" "c2|priv|true|"
expect "TC07c có container privileged" 5.5 FAIL
for m in "/var/run/docker.sock:/var/run/docker.sock" "/run/docker.sock:/tmp/d.sock" \
  "/run/user/1000/docker.sock:/var/run/docker.sock" "/:/host" "/var:/hostvar" \
  "/run:/hostrun" "/var/run:/hostrun"; do
  containers "c1|web|false|/data:/data" "c2|bad|false|$m"
  expect "TC07d mount $m" 5.32 FAIL
done
containers "c1|app|false|/var/lib/app:/app,/run/secrets:/run/secrets"
expect "TC07e mount /var/lib/app, /run/secrets (hợp lệ)" 5.32 PASS
containers
expect "TC07f không có container" 5.5 N/A
expect "TC07g không có container" 5.32 N/A
expect "TC07h daemon không chạy" 5.5 MANUAL FAKE_DOCKER_DOWN=1
expect "TC07i daemon không chạy" 5.32 MANUAL FAKE_DOCKER_DOWN=1

echo "================ PHẦN BỔ SUNG: AUDIT 1.1.x, docker.socket, containerd.sock ================"
# Dựng các đối tượng giả: binary, docker.socket, containerd.sock
reset2() {
  reset
  rm -rf "$BIN" "$SOCKUNIT" "$(dirname "$CSOCK")" "$SB/config.toml"
  mkdir -p "$BIN" "$(dirname "$CSOCK")"
  for b in dockerd containerd containerd-shim containerd-shim-runc-v2 runc; do
    touch "$BIN/$b"
    chmod 755 "$BIN/$b"
  done
  touch "$SOCKUNIT"
  chown root:root "$SOCKUNIT"
  chmod 644 "$SOCKUNIT"
  mksock "$CSOCK"
  chown root:root "$CSOCK"
  chmod 660 "$CSOCK"
}
all_rules() { # đủ rule cho 10 tiêu chí, viết theo đúng định dạng output của auditctl -l
  : >"$RULES"
  for p in "$BIN/dockerd" "$DIR" "$SVC" "$CSOCK" "$SOCK" "$JSON" "$BIN/containerd" \
    "$BIN/containerd-shim" "$BIN/containerd-shim-runc-v2" "$BIN/runc"; do
    echo "-w $p -p rwxa -k docker" >>"$RULES"
  done
}
A_IDS="1.1.3 1.1.6 1.1.7 1.1.8 1.1.9 1.1.11 1.1.14 1.1.15 1.1.17 1.1.18"

echo "== TC20 Có đủ audit rule -> PASS =="
reset2
all_rules
for id in $A_IDS; do expect "TC20 đủ rule ($id)" "$id" PASS; done

echo "== TC21 Chưa có audit rule (auditctl -l in 'No rules') -> FAIL =="
reset2
echo "No rules" >"$RULES"
for id in $A_IDS; do expect "TC21 không có rule ($id)" "$id" FAIL; done

echo "== TC22 Ca biên của audit rule =="
reset2
echo "-w $BIN/containerd-shim -p rwxa -k docker" >"$RULES"
expect "TC22a chỉ có rule containerd-shim -> containerd" 1.1.14 FAIL
expect "TC22b chỉ có rule containerd-shim -> shim" 1.1.15 PASS
reset2
echo "-a always,exit -F arch=b64 -S all -F path=$BIN/runc -F perm=x -F key=docker" >"$RULES"
expect "TC22c rule dạng -F path= cho runc" 1.1.18 PASS
reset2
mkdir -p "$SB/real"
mksock "$SB/real/docker.sock"
ln -sfn "$SB/real" "$SB/link"
echo "-w $SB/link/docker.sock -p rwxa -k docker" >"$RULES"
expect "TC22d rule ghi qua symlink (/var/run -> /run)" 1.1.9 PASS CIS_DOCKER_SOCKET="$SB/real/docker.sock"
reset2
echo "-w $DIR -p rwxa -k docker" >"$RULES"
expect "TC22e rule thư mục /etc/docker" 1.1.6 PASS
expect "TC22f rule thư mục không thay cho daemon.json" 1.1.11 FAIL
reset2
all_rules
rm -f "$BIN/containerd-shim"
expect "TC22g không có containerd-shim" 1.1.15 N/A
reset2
all_rules
rm -f "$JSON"
expect "TC22h không có daemon.json" 1.1.11 N/A
reset2
all_rules
rm -f "$SVC"
expect "TC22i không có docker.service" 1.1.7 N/A
reset2
expect "TC22j không đọc được audit rule" 1.1.3 MANUAL CIS_AUDIT_RULES_FILE="$SB/khong-co.rules"
mkdir -p "$SB/rules.d"
echo "-w $BIN/dockerd -p rwxa -k docker" >"$SB/rules.d/docker.rules"
expect "TC22l kernel không nạp rule, rule có trong file -> vẫn MANUAL" 1.1.3 MANUAL CIS_AUDIT_RULES_FILE="$SB/khong-co.rules" CIS_AUDIT_RULES_DIR="$SB/rules.d"
NOAUD="$SB/noaudit"
mkdir -p "$NOAUD"
for f in /usr/bin/*; do [[ "${f##*/}" == auditctl ]] || ln -sf "$f" "$NOAUD/${f##*/}"; done
expect "TC22k máy không có auditctl" 1.1.3 MANUAL CIS_AUDIT_RULES_FILE= PATH="$SB/bin:$NOAUD"

echo "== TC23 docker.socket (3.3, 3.4) =="
reset2
expect "TC23a mặc định root:root" 3.3 PASS
expect "TC23b mặc định 644" 3.4 PASS
chown "$OTHER" "$SOCKUNIT"
expect "TC23c owner $OTHER" 3.3 FAIL
reset2
chmod 664 "$SOCKUNIT"
expect "TC23d quyền 664" 3.4 FAIL
reset2
chmod 600 "$SOCKUNIT"
expect "TC23e quyền 600" 3.4 PASS
reset2
chmod 4644 "$SOCKUNIT"
expect "TC23f quyền 4644 (setuid)" 3.4 FAIL
reset2
rm -f "$SOCKUNIT"
expect "TC23g không có docker.socket" 3.3 N/A
expect "TC23h không có docker.socket" 3.4 N/A

echo "== TC24 containerd.sock (3.23, 3.24) =="
reset2
expect "TC24a mặc định root:root" 3.23 PASS
expect "TC24b mặc định 660" 3.24 PASS
chown root:docker "$CSOCK"
expect "TC24c root:docker (khác 3.15)" 3.23 FAIL
reset2
chmod 666 "$CSOCK"
expect "TC24d quyền 666" 3.24 FAIL
reset2
chmod 606 "$CSOCK"
expect "TC24e quyền 606 (nhỏ hơn về số)" 3.24 FAIL
reset2
chmod 600 "$CSOCK"
expect "TC24f quyền 600" 3.24 PASS
reset2
rm -f "$CSOCK"
expect "TC24g không có containerd.sock" 3.23 N/A
reset2
rm -f "$CSOCK"
touch "$CSOCK"
expect "TC24h là file thường" 3.24 MANUAL
reset2
mkdir -p "$SB/cd2"
mksock "$SB/cd2/c.sock"
chown root:root "$SB/cd2/c.sock"
chmod 660 "$SB/cd2/c.sock"
printf '[grpc]\n  address = "%s"\n' "$SB/cd2/containerd.sock" >"$SB/config.toml"
mv "$SB/cd2/c.sock" "$SB/cd2/containerd.sock"
expect "TC24i đọc vị trí socket từ config.toml" 3.23 PASS CIS_CONTAINERD_SOCKET=

echo "================ PHẦN MANUAL (manual/m_*.sh) ================"
KIND=manual
printf 'docker:x:999:alice,bob\nsudo:x:27:duy\n' >"$SB/group"
printf 'root:x:0:0::/root:/bin/bash\ncarol:x:1003:999::/home/carol:/bin/bash\n' >"$SB/passwd"
sleep 300 &
ROOTPID=$!
disown # tiến trình chạy bằng root
su nobody -s /bin/sh -c "exec sleep 300" 2>/dev/null &
disown
sleep 0.3
USERPID="$(pgrep -u nobody -n sleep)" # tiến trình chạy bằng nobody
trap 'kill $ROOTPID $USERPID 2>/dev/null; rm -rf "$SB"' EXIT
mkdir -p "$SB/rootdir"

echo "== TC08 1.1.1 phân vùng riêng =="
expect "TC08a DockerRootDir là mountpoint riêng" 1.1.1 PASS FAKE_ROOTDIR=/proc
expect "TC08b DockerRootDir chung phân vùng" 1.1.1 FAIL FAKE_ROOTDIR="$SB/rootdir"
expect "TC08c DockerRootDir không tồn tại" 1.1.1 MANUAL FAKE_ROOTDIR="$SB/khong-co"
expect "TC08d daemon không chạy" 1.1.1 MANUAL FAKE_DOCKER_DOWN=1

echo "== TC09 1.1.2 người dùng tin cậy =="
expect "TC09a chưa có danh sách duyệt" 1.1.2 MANUAL
expect "TC09b mọi tài khoản đã duyệt" 1.1.2 PASS CIS_TRUSTED_USERS=alice,bob,carol,duy
expect "TC09c có tài khoản ngoài danh sách" 1.1.2 FAIL CIS_TRUSTED_USERS=alice,duy
reset
echo "== TC10 2.3 log-level =="
expect "TC10a không đặt (mặc định info)" 2.3 PASS
printf '{\n  "log-level": "info"\n}\n' >"$JSON"
expect "TC10b daemon.json log-level info" 2.3 PASS
printf '{\n  "log-level": "debug"\n}\n' >"$JSON"
expect "TC10c daemon.json log-level debug" 2.3 FAIL
reset
DARGS="/usr/bin/dockerd --log-level=warn" expect "TC10d dockerd --log-level=warn" 2.3 FAIL
DARGS="__none__" expect "TC10e dockerd không chạy" 2.3 MANUAL

echo "== TC11 2.15 no-new-privileges =="
expect "TC11a không cấu hình" 2.15 FAIL
printf '{ "no-new-privileges": true }\n' >"$JSON"
expect "TC11b daemon.json no-new-privileges true" 2.15 PASS
reset
DARGS="/usr/bin/dockerd --no-new-privileges" expect "TC11c tham số --no-new-privileges" 2.15 PASS
DARGS="/usr/bin/dockerd --no-new-privileges=false" expect "TC11d tham số =false" 2.15 FAIL
DARGS="__none__" expect "TC11e dockerd không chạy" 2.15 MANUAL

echo "== TC12 Manual dùng lại check có sẵn =="
reset
containers "c1|web|false|/data:/data"
expect "TC12a 3.17 daemon.json root:root" 3.17 PASS
expect "TC12b 3.18 daemon.json 644" 3.18 PASS
expect "TC12c 5.5 không privileged" 5.5 PASS
expect "TC12d 5.32 không mount socket" 5.32 PASS
chmod 666 "$JSON"
expect "TC12e 3.18 daemon.json 666" 3.18 FAIL

PORT0='{"80/tcp":[{"HostIp":"0.0.0.0","HostPort":"8088"}]}'
PORTL='{"80/tcp":[{"HostIp":"127.0.0.1","HostPort":"8080"}]}'
PORTE='{"80/tcp":[{"HostIp":"","HostPort":"8081"}]}'
DEV='[{"PathOnHost":"/dev/fuse","PathInContainer":"/dev/fuse","CgroupPermissions":"rwm"}]'

echo "== TC13 4.1 user trong container =="
: >"$SB/containers"
crow c1 app true "$USERPID" 1000 268435456 '{}' '[]' null '' healthy
expect "TC13a chạy bằng nobody" 4.1 PASS
crow c2 web true "$ROOTPID" '' 268435456 '{}' '[]' null '' healthy
expect "TC13b có container uid=0" 4.1 FAIL
: >"$SB/containers"
crow c3 x true 999999 '' 0 '{}' '[]' null '' healthy
expect "TC13c không đọc được UID" 4.1 MANUAL
: >"$SB/containers"
crow c4 x false 0 '' 0 '{}' '[]' null '' none
expect "TC13d chỉ có container đã dừng" 4.1 N/A

echo "== TC14 5.11 giới hạn bộ nhớ =="
: >"$SB/containers"
crow c1 a true 1 '' 268435456 '{}' '[]' null '' healthy
crow c2 b false 0 '' 536870912 '{}' '[]' null '' none
expect "TC14a mọi container có --memory" 5.11 PASS
crow c3 c false 0 '' 0 '{}' '[]' null '' none
expect "TC14b có container Memory=0 (kể cả đã dừng)" 5.11 FAIL

echo "== TC15 5.14 bind cổng =="
: >"$SB/containers"
crow c1 web true 1 '' 0 "$PORTL" '[]' null '' healthy
crow c2 job true 1 '' 0 '{}' '[]' null '' healthy
expect "TC15a bind 127.0.0.1" 5.14 PASS
crow c3 shop true 1 '' 0 "$PORT0" '[]' null '' healthy
expect "TC15b bind 0.0.0.0" 5.14 FAIL
: >"$SB/containers"
crow c1 web true 1 '' 0 "$PORTE" '[]' null '' healthy
expect "TC15c HostIp rỗng" 5.14 FAIL
: >"$SB/containers"
crow c1 web false 0 '' 0 "$PORT0" '[]' null '' none
expect "TC15d chỉ container đã dừng" 5.14 N/A

echo "== TC16 5.18 thiết bị host =="
: >"$SB/containers"
crow c1 a true 1 '' 0 '{}' '[]' null '' healthy
crow c2 b false 0 '' 0 '{}' null null '' none
expect "TC16a Devices rỗng" 5.18 PASS
crow c3 fuse true 1 '' 0 '{}' "$DEV" null '' healthy
expect "TC16b có --device /dev/fuse" 5.18 MANUAL

echo "== TC17 5.22 seccomp =="
: >"$SB/containers"
crow c1 a true 1 '' 0 '{}' '[]' null '' healthy
crow c2 b true 1 '' 0 '{}' '[]' '["no-new-privileges"]' '' healthy
expect "TC17a mặc định" 5.22 PASS
crow c3 c true 1 '' 0 '{}' '[]' '["seccomp=unconfined"]' '' healthy
expect "TC17b seccomp=unconfined" 5.22 FAIL
: >"$SB/containers"
crow c1 a true 1 '' 0 '{}' '[]' null '' healthy
expect "TC17c engine không báo seccomp" 5.22 MANUAL FAKE_SECOPTS='["name=cgroupns"]'

echo "== TC18 5.25 cgroup =="
: >"$SB/containers"
crow c1 a true 1 '' 0 '{}' '[]' null '' healthy
expect "TC18a CgroupParent rỗng" 5.25 PASS
crow c2 b true 1 '' 0 '{}' '[]' null '/custom.slice' healthy
expect "TC18b --cgroup-parent tùy chỉnh" 5.25 FAIL

echo "== TC19 5.27 health check =="
: >"$SB/containers"
crow c1 a true 1 '' 0 '{}' '[]' null '' healthy
crow c2 b true 1 '' 0 '{}' '[]' null '' starting
crow c3 old false 0 '' 0 '{}' '[]' null '' none
expect "TC19a healthy/starting" 5.27 PASS
crow c4 d true 1 '' 0 '{}' '[]' null '' none
expect "TC19b không có HEALTHCHECK" 5.27 FAIL
: >"$SB/containers"
crow c1 a true 1 '' 0 '{}' '[]' null '' unhealthy
expect "TC19c unhealthy" 5.27 FAIL
: >"$SB/containers"
expect "TC19d không có container" 5.27 N/A
expect "TC19e daemon không chạy" 5.27 MANUAL FAKE_DOCKER_DOWN=1

echo "-----------------------------------------------------------------"
echo "Kết quả: $ok/$total ca kiểm thử đúng kỳ vọng"
((ok == total))
