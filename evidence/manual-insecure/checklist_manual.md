# Checklist xác nhận tiêu chí Manual – CIS Docker Benchmark v1.9.0

- Host: fedorix | 2026-11-30 18:53:37 | user: root
- Docker: Docker version 29.10.0, build fdd4b8e
- Bằng chứng thô: `raw/<mã>.txt` (lệnh Audit nguyên văn của CIS + output)
- Người kiểm tra: ............................................  Ngày ký: ......../......../........

Cột **Đề xuất** do `audit_manual.sh` sinh ra. Người kiểm tra đọc bằng chứng, đánh dấu **Kết luận cuối**, và ghi lý do nếu khác đề xuất.

| Mã | Nhóm | Tiêu chí | Đề xuất | Bằng chứng tóm tắt | Kết luận cuối | Ghi chú |
|---|---|---|---|---|---|---|
| 4.1 | 4 Images | Container chạy bằng user không phải root | **FAIL** | 2/13 container đang chạy bằng root: boutique-portainer-1(uid=0, User=''), boutique-cadvisor-1(uid=0, User='') -> sửa: thêm USER <tên> vào Dockerfile hoặc chạy với --user | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.5 | 5 Runtime | Không dùng privileged container | **FAIL** | 1/13 container privileged: /boutique-cadvisor-1 -> sửa: tạo lại container KHÔNG dùng --privileged (privileged: false trong compose) | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.18 | 5 Runtime | Không cấp thiết bị host cho container | **MANUAL** | container có thiết bị host: boutique-cadvisor-1 /dev/kmsg:/dev/kmsg:rwm -> người kiểm tra xác nhận thiết bị có cần không và bỏ quyền 'm' nếu không cần | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.32 | 5 Runtime (bổ sung) | Không mount docker.sock vào container | **FAIL** | 3 mount vi phạm / 13 container: /boutique-portainer-1 /var/run/docker.sock:/var/run/docker.sock (mount trực tiếp docker.sock); /boutique-cadvisor-1 /:/rootfs (mount thư mục cha chứa docker.sock); /boutique-cadvisor-1 /var/run:/var/run (mount thư mục cha chứa docker.sock) -> sửa: bỏ volume chứa docker.sock khỏi container | ☐ PASS ☐ FAIL ☐ N/A | |
