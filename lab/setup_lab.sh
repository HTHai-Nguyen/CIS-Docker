#!/usr/bin/env bash
# =============================================================================
# lab/setup_lab.sh — Dựng hệ thống THẬT để thử cisdock:
#   Docker Engine (docker-ce) chạy bằng systemd ngay trong Ubuntu/WSL,
#   có /usr/lib/systemd/system/docker.service và /etc/docker/daemon.json.
# Cài theo hướng dẫn chính thức: https://docs.docker.com/engine/install/ubuntu/
# Cách dùng:  sudo ./lab/setup_lab.sh
# =============================================================================
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Cần chạy bằng sudo."; exit 1; }
say() { printf '\n==> %s\n' "$*"; }

# 1. Phải là Ubuntu
. /etc/os-release
[[ "$ID" == "ubuntu" ]] || { echo "Script chỉ hỗ trợ Ubuntu (đang là $ID)."; exit 1; }

# 2. systemd phải đang chạy (WSL mặc định có thể chưa bật)
if [[ "$(ps -p 1 -o comm=)" != "systemd" ]]; then
    echo "systemd CHƯA chạy (PID 1 = $(ps -p 1 -o comm=))."
    if grep -qi microsoft /proc/version; then
        echo "Đang ở WSL -> bật systemd trong /etc/wsl.conf ..."
        if ! grep -q '^systemd=true' /etc/wsl.conf 2>/dev/null; then
            printf '[boot]\nsystemd=true\n' >> /etc/wsl.conf
        fi
        cat /etc/wsl.conf
        echo
        echo "Bước tiếp theo: mở PowerShell gõ   wsl --terminate ${WSL_DISTRO_NAME:-<tên-distro>}"
        echo "(chỉ tắt distro này, không ảnh hưởng Docker Desktop / distro khác)"
        echo "rồi mở lại Ubuntu và chạy lại:     sudo ./lab/setup_lab.sh"
    fi
    exit 1
fi

# 3. Không được dùng Docker Desktop (khi đó docker.service//etc/docker nằm trong VM của Desktop)
#    Bỏ qua docker nằm ở /mnt/c/... : đó chỉ là PATH của Windows được nối vào WSL,
#    sau khi cài docker-ce thì /usr/bin/docker sẽ đứng trước và được dùng.
while IFS= read -r d; do
    [[ -z "$d" ]] && continue
    [[ "$d" == /mnt/c/* ]] && continue
    dpath="$(readlink -f "$d")"
    if [[ "$dpath" == /mnt/wsl/docker-desktop* ]]; then
        echo "Lệnh docker ($d) đang trỏ tới Docker Desktop WSL integration."
        echo "Hãy tắt WSL Integration: Docker Desktop > Settings > Resources"
        echo "> WSL integration > bỏ chọn ${WSL_DISTRO_NAME:-distro này}, Apply & restart; rồi chạy lại."
        echo "Khuyến nghị: dùng một distro RIÊNG cho lab để giữ nguyên Docker Desktop cho việc khác."
        exit 1
    fi
done < <(type -ap docker 2>/dev/null)

# 4. Gỡ gói xung đột, cài Docker Engine từ repo chính thức
say "Gỡ các gói docker không chính thức (nếu có)"
for p in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
    apt-get remove -y "$p" >/dev/null 2>&1 || true
done

say "Thêm repo Docker chính thức"
apt-get update -y
apt-get install -y ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] \
https://download.docker.com/linux/ubuntu ${UBUNTU_CODENAME:-$VERSION_CODENAME} stable" \
    > /etc/apt/sources.list.d/docker.list
apt-get update -y

say "Cài docker-ce"
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 5. Tạo /etc/docker/daemon.json tối thiểu (để có đối tượng cho 3.5, 3.6, 3.17, 3.18)
say "Tạo /etc/docker/daemon.json"
install -d -m 0755 -o root -g root /etc/docker
if [[ ! -f /etc/docker/daemon.json ]]; then
    cat > /etc/docker/daemon.json <<'JSON'
{
  "log-driver": "json-file",
  "log-opts": { "max-size": "10m", "max-file": "3" }
}
JSON
fi
chown root:root /etc/docker/daemon.json; chmod 644 /etc/docker/daemon.json

say "Bật và khởi động Docker"
systemctl enable --now docker
systemctl restart docker

# 6. Kiểm tra
say "Kiểm tra hệ thống lab"
systemctl is-active docker
systemctl show -p FragmentPath docker.service
svc="$(systemctl show -p FragmentPath --value docker.service)"
stat -c '%U:%G %a %n' "$svc" /etc/docker /etc/docker/daemon.json /var/run/docker.sock
/usr/bin/docker version --format 'Server: {{.Server.Version}} ({{.Server.Os}})'
/usr/bin/docker run --rm hello-world | head -2
echo
echo "XONG. Chạy thử:  sudo ./run_p1.sh   và   sudo ./tests/verify_vs_cis.sh"
echo "(Muốn dùng docker không cần sudo: sudo usermod -aG docker \$USER rồi đăng nhập lại."
echo " Lưu ý: việc này liên quan tiêu chí 1.1.2 ở cuối kỳ.)"
