#!/usr/bin/env bash
# =============================================================================
# lab/boutique/up.sh — Khởi động Google Online Boutique trên Docker Engine lab
# Cách dùng:
#   sudo ./lab/boutique/up.sh                      # cửa hàng (12 container)
#   sudo ./lab/boutique/up.sh --load               # + giả lập khách hàng
#   sudo ./lab/boutique/up.sh --insecure           # + portainer, cadvisor (vi phạm CIS)
#   sudo ./lab/boutique/up.sh --load --insecure    # tất cả
# =============================================================================
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
command -v docker >/dev/null || { echo "Chưa có docker. Chạy lab/setup_lab.sh trước."; exit 1; }
docker info >/dev/null 2>&1 || { echo "Không kết nối được Docker daemon (thiếu sudo?)."; exit 1; }
[[ -f .env ]] || cp .env.example .env
# shellcheck disable=SC1091
source .env

PROFILE=()
for a in "$@"; do
    case "$a" in
        --load)     PROFILE+=(--profile load) ;;
        --insecure) PROFILE+=(--profile insecure) ;;
        *) echo "Tham số không hợp lệ: $a"; exit 1 ;;
    esac
done

echo "==> Kéo image (lần đầu ~1-2 GB, mất vài phút) và khởi động"
docker compose "${PROFILE[@]}" up -d

echo "==> Chờ cửa hàng sẵn sàng"
URL="http://127.0.0.1:${SHOP_PORT}"
code=""
for _ in $(seq 1 90); do
    code="$(curl -s -o /dev/null -w '%{http_code}' "$URL/" || true)"
    [[ "$code" == "200" ]] && break
    sleep 2
done
echo "HTTP $URL/ -> ${code:-không phản hồi}"
[[ "$code" == "200" ]] || echo "Chưa lên. Xem lỗi: sudo docker compose -f lab/boutique/docker-compose.yml logs frontend"

docker compose "${PROFILE[@]}" ps --format 'table {{.Service}}\t{{.Status}}\t{{.Ports}}'
cat <<INFO

================= TRUY CẬP TỪ TRÌNH DUYỆT WINDOWS =================
 Online Boutique : http://localhost:${SHOP_PORT}
INFO
[[ " ${PROFILE[*]} " == *" insecure "* ]] && cat <<INFO
 Portainer (5.32): http://localhost:${PORTAINER_PORT}
 cAdvisor  (5.5) : http://localhost:${CADVISOR_PORT}
INFO
echo "===================================================================="
echo "Xem cấu hình bảo mật container: sudo ./lab/boutique/status.sh"
