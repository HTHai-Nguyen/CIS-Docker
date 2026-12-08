#!/usr/bin/env bash
# =============================================================================
# lab/boutique/status.sh — Bảng QUAN SÁT cấu hình bảo mật các container đang chạy
# (user, read-only, privileged, mount docker.sock, port) bằng docker inspect.
# Kết luận PASS/FAIL thuộc các check 5.x của nhóm.
# =============================================================================
set -uo pipefail
cd "$(dirname "$(readlink -f "$0")")" || exit 1
printf '%-34s %-10s %-9s %-11s %-12s %s\n' CONTAINER USER READONLY PRIVILEGED DOCKER.SOCK PORTS
for id in $(docker ps -q); do
    IFS='|' read -r name user ro priv < <(docker inspect -f \
        '{{.Name}}|{{.Config.User}}|{{.HostConfig.ReadonlyRootfs}}|{{.HostConfig.Privileged}}' "$id")
    sock="$(docker inspect -f '{{range .Mounts}}{{.Source}} {{end}}' "$id" \
            | grep -Eq '(^| )/(var/)?run(/docker\.sock)?( |$)' && echo "CÓ" || echo "không")"
    ports="$(docker port "$id" | awk '{print $3}' | sort -u | paste -sd, -)"
    printf '%-34s %-10s %-9s %-11s %-12s %s\n' "${name#/}" "${user:-root}" "$ro" "$priv" "$sock" "${ports:--}"
done
