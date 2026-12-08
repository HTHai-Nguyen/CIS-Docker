# Checklist xác nhận tiêu chí Manual – CIS Docker Benchmark v1.9.0

- Host: fedorix | 2026-11-30 18:58:38 | user: root
- Docker: Docker version 29.10.0, build fdd4b8e
- Bằng chứng thô: `raw/<mã>.txt` (lệnh Audit nguyên văn của CIS + output)
- Người kiểm tra: ............................................  Ngày ký: ......../......../........

Cột **Đề xuất** do `audit_manual.sh` sinh ra. Người kiểm tra đọc bằng chứng, đánh dấu **Kết luận cuối**, và ghi lý do nếu khác đề xuất.

| Mã | Nhóm | Tiêu chí | Đề xuất | Bằng chứng tóm tắt | Kết luận cuối | Ghi chú |
|---|---|---|---|---|---|---|
| 2.3 | 2 Daemon | Log level của daemon là info | **PASS** | tham số dockerd: không đặt; /etc/docker/daemon.json log-level: không đặt (mặc định của Docker là info) | ☐ PASS ☐ FAIL ☐ N/A | |
| 2.15 | 2 Daemon | Hạn chế container nhận thêm đặc quyền | **PASS** | dockerd --no-new-privileges: không đặt; daemon.json no-new-privileges: true | ☐ PASS ☐ FAIL ☐ N/A | |
| 3.17 | 3 Files | daemon.json owner root:root | **PASS** | /etc/docker/daemon.json owner=root:root (yêu cầu root:root) | ☐ PASS ☐ FAIL ☐ N/A | |
| 3.18 | 3 Files | daemon.json quyền 644 hoặc chặt hơn | **PASS** | /etc/docker/daemon.json mode=644 (yêu cầu 644 hoặc chặt hơn) | ☐ PASS ☐ FAIL ☐ N/A | |
