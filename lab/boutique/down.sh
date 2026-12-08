#!/usr/bin/env bash
# lab/boutique/down.sh — Dừng Online Boutique (và các profile tùy chọn)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
docker compose --profile load --profile insecure down
