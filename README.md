# cisdock – Công cụ kiểm tra CIS Docker Benchmark v1.9.0 (34 tiêu chí + 5.32)

Công cụ tách rõ hai loại tiêu chí theo đúng phân loại của CIS:

| Lệnh | Loại | Làm gì | Ai kết luận |
|---|---|---|---|
| `run_all.sh` | **Automated** (20 = 6 ban đầu + 14 bổ sung) | Kiểm tra và kết luận PASS / FAIL / N/A | Script |
| `audit_manual.sh` | **Manual** (14 + 5.32 bổ sung) | Chạy nguyên văn lệnh Audit của CIS, lưu bằng chứng thô, đưa ra **kết luận đề xuất** | **Người kiểm tra** xác nhận trong `checklist_manual.md` |
| `remediation/fix_2_15.sh` | Remediation | Sửa có kiểm soát cho 2.15 (tiêu chí duy nhất được sửa), có sao lưu và hoàn tác | Người chạy xác nhận |

Toàn bộ công cụ chỉ **đọc** hệ thống. Ngoại lệ duy nhất là `fix_2_15.sh`, và script này chỉ chạy khi người dùng gọi trực tiếp.

## 34 tiêu chí

20 tiêu chí ban đầu của đề tài cộng 14 tiêu chí Automated bổ sung (đánh dấu *bổ sung*).

| Nhóm CIS | Mã | Nội dung | Loại CIS | Xử lý bởi |
|---|---|---|---|---|
| 1 Host | 1.1.1 | Phân vùng riêng cho dữ liệu Docker | Manual | `manual/m_1_1_1.sh` |
| 1 Host | 1.1.2 | Chỉ người dùng tin cậy điều khiển Docker daemon | Manual | `manual/m_1_1_2.sh` (luôn cần người duyệt) |
| 1 Host (audit) | 1.1.3 | Audit rule cho dockerd (L1) *bổ sung* | Automated | `checks/check_1_1_3.sh` |
| 1 Host (audit) | 1.1.6 | Audit rule cho /etc/docker (L1) *bổ sung* | Automated | `checks/check_1_1_6.sh` |
| 1 Host (audit) | 1.1.7 | Audit rule cho docker.service (L2) *bổ sung* | Automated | `checks/check_1_1_7.sh` |
| 1 Host (audit) | 1.1.8 | Audit rule cho containerd.sock (L2) *bổ sung* | Automated | `checks/check_1_1_8.sh` |
| 1 Host (audit) | 1.1.9 | Audit rule cho docker.sock (L2) *bổ sung* | Automated | `checks/check_1_1_9.sh` |
| 1 Host (audit) | 1.1.11 | Audit rule cho daemon.json (L2) *bổ sung* | Automated | `checks/check_1_1_11.sh` |
| 1 Host (audit) | 1.1.14 | Audit rule cho /usr/bin/containerd (L2) *bổ sung* | Automated | `checks/check_1_1_14.sh` |
| 1 Host (audit) | 1.1.15 | Audit rule cho /usr/bin/containerd-shim (L2) *bổ sung* | Automated | `checks/check_1_1_15.sh` |
| 1 Host (audit) | 1.1.17 | Audit rule cho /usr/bin/containerd-shim-runc-v2 (L2) *bổ sung* | Automated | `checks/check_1_1_17.sh` |
| 1 Host (audit) | 1.1.18 | Audit rule cho /usr/bin/runc (L2) *bổ sung* | Automated | `checks/check_1_1_18.sh` |
| 2 Daemon | 2.3 | log-level là info | Manual | `manual/m_2_3.sh` |
| 2 Daemon | 2.15 | Hạn chế nhận thêm đặc quyền | Manual | `manual/m_2_15.sh` + `remediation/fix_2_15.sh` |
| 3 Files | 3.1 | docker.service owner root:root | Automated | `checks/check_3_1.sh` |
| 3 Files | 3.2 | docker.service quyền ≤ 644 | Automated | `checks/check_3_2.sh` |
| 3 Files | 3.3 | docker.socket owner root:root *bổ sung* | Automated | `checks/check_3_3.sh` |
| 3 Files | 3.4 | docker.socket quyền ≤ 644 *bổ sung* | Automated | `checks/check_3_4.sh` |
| 3 Files | 3.5 | /etc/docker owner root:root | Automated | `checks/check_3_5.sh` |
| 3 Files | 3.6 | /etc/docker quyền ≤ 755 | Automated | `checks/check_3_6.sh` |
| 3 Files | 3.15 | docker.sock owner root:docker | Automated | `checks/check_3_15.sh` |
| 3 Files | 3.16 | docker.sock quyền ≤ 660 | Automated | `checks/check_3_16.sh` |
| 3 Files | 3.23 | containerd.sock owner root:root *bổ sung* | Automated | `checks/check_3_23.sh` |
| 3 Files | 3.24 | containerd.sock quyền ≤ 660 *bổ sung* | Automated | `checks/check_3_24.sh` |
| 3 Files | 3.17 | daemon.json owner root:root | Manual | `manual/m_3_17.sh` → gọi lại `checks/check_3_17.sh` |
| 3 Files | 3.18 | daemon.json quyền ≤ 644 | Manual | `manual/m_3_18.sh` → gọi lại `checks/check_3_18.sh` |
| 4 Images | 4.1 | Container chạy bằng user không phải root | Manual | `manual/m_4_1.sh` |
| 5 Runtime | 5.5 | Không dùng privileged container | Manual | `manual/m_5_5.sh` → gọi lại `checks/check_5_5.sh` |
| 5 Runtime | 5.11 | Giới hạn bộ nhớ container | Manual | `manual/m_5_11.sh` |
| 5 Runtime | 5.14 | Cổng bind vào interface cụ thể | Manual | `manual/m_5_14.sh` |
| 5 Runtime | 5.18 | Không cấp thiết bị host | Manual | `manual/m_5_18.sh` |
| 5 Runtime | 5.22 | Không tắt seccomp mặc định | Manual | `manual/m_5_22.sh` |
| 5 Runtime | 5.25 | Container dùng cgroup mặc định | Manual | `manual/m_5_25.sh` |
| 5 Runtime | 5.27 | Container có health check | Manual | `manual/m_5_27.sh` |
| bổ sung | 5.32 | Không mount docker.sock vào container | Manual | `manual/m_5_32.sh` → gọi lại `checks/check_5_32.sh` |

## Quy tắc cho các tiêu chí audit 1.1.x (bổ sung)

| Tình huống | Kết quả |
|---|---|
| Đối tượng (file, thư mục, socket, binary) không tồn tại | N/A (theo CIS: "not applicable") |
| Không chạy được `auditctl -l` (chưa cài auditd, thiếu sudo, kernel không hỗ trợ audit) | MANUAL kèm lý do |
| Có rule `-w <đường dẫn>` hoặc `-F path=/dir=<đường dẫn>` | PASS, evidence in nguyên dòng rule |
| Không có rule | FAIL, gợi ý dòng cần thêm vào `/etc/audit/rules.d/docker.rules` |

Khác lệnh Audit gốc (`auditctl -l | grep <đường dẫn>`): cisdock so khớp **trọn đường dẫn** sau khi giải symlink. Vì vậy rule của `/usr/bin/containerd-shim` không bị tính nhầm cho `/usr/bin/containerd`, và rule ghi theo `/var/run/docker.sock` vẫn được nhận cho `/run/docker.sock`.

## Quy tắc đề xuất kết luận cho tiêu chí Manual (theo phần Audit của CIS)

| Mã | Đọc gì (lệnh Audit CIS) | PASS | FAIL | MANUAL / N/A |
|---|---|---|---|---|
| 1.1.1 | `mountpoint -- "$(docker info -f '{{.DockerRootDir}}')"` | là mountpoint riêng | nằm chung phân vùng | daemon lỗi → MANUAL. Trên WSL2 ghi chú giới hạn môi trường |
| 1.1.2 | `getent group docker`, nhóm sudo/admin/wheel, quyền socket | mọi tài khoản ∈ `CIS_TRUSTED_USERS` | có tài khoản ngoài danh sách | chưa có danh sách → **MANUAL** |
| 2.3 | `ps -ef \| grep dockerd`, `log-level` trong daemon.json | không đặt hoặc `info` | mức khác info | dockerd không chạy → MANUAL |
| 2.15 | `ps -ef \| grep dockerd`, daemon.json, (tùy chọn) `NoNewPrivs` | `--no-new-privileges` hoặc `"no-new-privileges": true` | không cấu hình hoặc `=false` | bật nhưng runtime không xác nhận → MANUAL |
| 4.1 | UID hiệu lực của PID 1 trong container đang chạy | không container nào UID 0 | có container UID 0 | không đọc được UID → MANUAL. Không có container chạy → N/A |
| 5.11 | `HostConfig.Memory` (mọi container) | đều > 0 | có Memory = 0 | không có container → N/A |
| 5.14 | `NetworkSettings.Ports` (container đang chạy) | cổng bind IP cụ thể / không công bố cổng | bind `0.0.0.0`, `::` hoặc rỗng | không có container chạy → N/A |
| 5.18 | `HostConfig.Devices` | đều `[]` | — | có thiết bị → **MANUAL** (CIS yêu cầu xem xét) |
| 5.22 | `HostConfig.SecurityOpt` + `docker info` | không có `seccomp=unconfined` | có `seccomp=unconfined` | engine không báo seccomp → MANUAL |
| 5.25 | `HostConfig.CgroupParent` | đều rỗng | có giá trị tùy chỉnh | không có container → N/A |
| 5.27 | `State.Health` (container đang chạy) | healthy / starting | không có HEALTHCHECK hoặc unhealthy | không có container chạy → N/A |

Một số dịch vụ khởi động bằng root rồi mới hạ quyền (CIS ghi chú ở 4.1). Đó là lý do kết luận cuối cùng của mọi tiêu chí Manual luôn do người kiểm tra xác nhận.

## Cấu trúc

```
cisdock/
├── run_all.sh                 # 20 Automated: -o log, --only, --group, --list
├── audit_manual.sh            # 14 Manual + 5.32: -o thư mục, --only, --no-save, --list
├── lib/common.sh              # report, find_unit_file, check_owner, check_perm_max, mode_within,
│                              # list_containers, container_rows, raw_sh, group_members, dockerd_args, json_value
├── checks/                    # check tự động (1.1.x audit, 3.1–3.6, 3.15–3.18, 3.23, 3.24, 5.5, 5.32)
├── manual/                    # m_<mã>.sh: thu bằng chứng + đề xuất kết luận cho từng tiêu chí Manual
├── remediation/fix_2_15.sh    # sửa có kiểm soát cho 2.15 (sao lưu, validate, restart, xác minh, --rollback)
├── tests/
│   ├── test_all.sh            # 170 ca kiểm thử sandbox (file/socket tạm + docker giả lập + audit rule giả)
│   ├── verify_vs_cis.sh       # đối chiếu lệnh Audit nguyên văn của CIS (nhóm 3, 5.5, 5.32)
│   ├── demo_real.sh           # demo thật PASS -> FAIL -> khôi phục -> PASS
│   └── fixtures/fake_docker   # docker giả lập
├── evidence/                  # log bằng chứng
├── lab/                       # setup_lab.sh (Docker Engine + systemd), boutique/ (Online Boutique)
└── docs/                      # sơ đồ kiến trúc
```

## Cách chạy

```bash
chmod +x run_all.sh audit_manual.sh checks/*.sh manual/*.sh remediation/*.sh tests/*.sh tests/fixtures/fake_docker

# 1) Tiêu chí Automated
sudo ./run_all.sh -o evidence/run_all.log
sudo ./run_all.sh --group 1                 # chỉ nhóm audit 1.1.x
sudo ./lab/setup_audit.sh                   # (lab) cài auditd + nạp rule -> 1.1.x chuyển FAIL -> PASS
sudo ./lab/setup_audit.sh --remove          # (lab) xóa rule -> quay về FAIL

# 2) Tiêu chí Manual: lưu summary.log, raw/<mã>.txt, checklist_manual.md
sudo ./audit_manual.sh -o evidence/manual-lab
sudo CIS_TRUSTED_USERS="duyvo" ./audit_manual.sh --only 1.1.2 --no-save    # sau khi đã duyệt danh sách user

# 3) Remediation 2.15 (log trước/sau), hoàn tác nếu cần
sudo CIS_NNP_IMAGE=alpine:3.20 ./remediation/fix_2_15.sh
sudo ./remediation/fix_2_15.sh --rollback

# 4) Kiểm thử
sudo ./tests/test_all.sh
sudo ./tests/verify_vs_cis.sh -o evidence/verify_vs_cis.log
sudo ./tests/demo_real.sh -o evidence/demo_real.log        # CHỈ trên máy lab/VM
```

**Thứ tự khuyến nghị khi lấy bằng chứng:** chạy `audit_manual.sh` (trạng thái ban đầu) → `fix_2_15.sh` → chạy lại `audit_manual.sh --only 2.3,2.15,3.17,3.18` (trạng thái sau sửa). Lý do: bước sửa 2.15 có thể tạo ra `daemon.json`, làm 3.17/3.18 chuyển từ N/A sang có kết quả. Báo cáo cần ghi rõ cả hai trạng thái.

## Quy ước kết quả

```
[5.14] FAIL   | Cổng container bind vào interface cụ thể của host | evidence: cổng bind mọi interface: shop 0.0.0.0:8088 -> sửa: -p 127.0.0.1:8088:80
```

| Trạng thái | Exit code | Ý nghĩa |
|---|---|---|
| PASS | 0 | Đạt |
| FAIL | 1 | Không đạt (evidence có lệnh sửa gợi ý) |
| MANUAL | 2 | Không tự kết luận được, cần người kiểm tra |
| N/A | 3 | Không áp dụng: đối tượng không tồn tại, hoặc không có container |

## Biến môi trường

| Biến | Dùng cho | Mặc định |
|---|---|---|
| `CIS_DOCKER_SERVICE_PATH` | 3.1, 3.2 | theo `systemctl show -p FragmentPath` |
| `CIS_ETC_DOCKER_DIR` | 3.5, 3.6 | `/etc/docker` |
| `CIS_DAEMON_JSON` | 3.17, 3.18, 2.3, 2.15 | `$CIS_ETC_DOCKER_DIR/daemon.json` |
| `CIS_DOCKER_SOCKET` | 3.15, 3.16, 1.1.2 | `/var/run/docker.sock` |
| `CIS_MISSING_STATUS` | 3.5, 3.6 | `N/A` |
| `CIS_TRUSTED_USERS` | 1.1.2 | (trống → MANUAL) |
| `CIS_NNP_IMAGE` | 2.15 xác minh runtime | (trống → bỏ qua) ; `fix_2_15.sh` mặc định `alpine:3.20` |
| `CIS_DOCKER_SOCKET_UNIT_PATH` | 3.3, 3.4 | theo `systemctl show -p FragmentPath docker.socket` |
| `CIS_BIN_DIR` | 1.1.3, 1.1.14 – 1.1.18 | `/usr/bin` |
| `CIS_CONTAINERD_SOCKET` | 1.1.8, 3.23, 3.24 | đọc `address` trong `/etc/containerd/config.toml`, mặc định `/run/containerd/containerd.sock` |
| `CIS_CONTAINERD_CONFIG` | 1.1.8, 3.23, 3.24 | `/etc/containerd/config.toml` |
| `CIS_AUDIT_RULES_FILE` | kiểm thử 1.1.x | (trống → chạy `auditctl -l`) |
| `CIS_DOCKERD_ARGS`, `CIS_GROUP_FILE`, `CIS_PASSWD_FILE` | kiểm thử | đọc từ hệ thống |

## Lưu ý môi trường WSL2
- 1.1.x: cần `sudo apt install auditd` và kernel WSL2 phải hỗ trợ audit. Nếu `auditctl -l` báo lỗi, các tiêu chí này là MANUAL và cần ghi là giới hạn môi trường.
- 1.1.1: cả distro nằm trên một ổ ảo `ext4.vhdx`, nên thường FAIL. Script có ghi chú giới hạn môi trường; báo cáo cần nêu rõ.
- Docker Desktop không có `docker.service` và `/etc/docker` trong WSL. Phải dùng Docker Engine + systemd (`lab/setup_lab.sh`).
- `fix_2_15.sh` restart Docker. Các container không có restart policy sẽ dừng lại; cần chạy lại nếu muốn tiếp tục demo.
