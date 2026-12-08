# Checklist xác nhận tiêu chí Manual – CIS Docker Benchmark v1.9.0

- Host: fedorix | 2026-12-08 07:47:03 | user: root
- Docker: Docker version 29.10.1, build c48360f
- Bằng chứng thô: `raw/<mã>.txt` (lệnh Audit nguyên văn của CIS + output)
- Người kiểm tra: ............................................  Ngày ký: ......../......../........

Cột **Đề xuất** do `audit_manual.sh` sinh ra. Người kiểm tra đọc bằng chứng, đánh dấu **Kết luận cuối**, và ghi lý do nếu khác đề xuất.

| Mã | Nhóm | Tiêu chí | Đề xuất | Bằng chứng tóm tắt | Kết luận cuối | Ghi chú |
|---|---|---|---|---|---|---|
| 1.1.1 | 1 Host | Phân vùng riêng cho dữ liệu Docker | **FAIL** | DockerRootDir=/var/lib/docker KHÔNG phải mountpoint, nằm chung phân vùng '/' (/dev/sdb5) -> sửa: tạo phân vùng/LVM riêng cho /var/lib/docker | ☐ PASS ☐ FAIL ☐ N/A | |
| 1.1.2 | 1 Host | Chỉ người dùng tin cậy điều khiển Docker daemon | **MANUAL** | nhóm docker: [henry]; nhóm sudo/admin/wheel: [henry]; docker.sock: root:docker 660 -> người kiểm tra xác nhận từng tài khoản là tin cậy (hoặc chạy lại với CIS_TRUSTED_USERS=...) | ☐ PASS ☐ FAIL ☐ N/A | |
| 2.3 | 2 Daemon | Log level của daemon là info | **PASS** | tham số dockerd: không đặt; /etc/docker/daemon.json log-level: không đặt (mặc định của Docker là info) | ☐ PASS ☐ FAIL ☐ N/A | |
| 2.15 | 2 Daemon | Hạn chế container nhận thêm đặc quyền | **FAIL** | dockerd --no-new-privileges: không đặt; daemon.json no-new-privileges: không đặt -> sửa: thêm "no-new-privileges": true vào daemon.json, dockerd --validate, restart docker | ☐ PASS ☐ FAIL ☐ N/A | |
| 3.17 | 3 Files | daemon.json owner root:root | **PASS** | /etc/docker/daemon.json owner=root:root (yêu cầu root:root) | ☐ PASS ☐ FAIL ☐ N/A | |
| 3.18 | 3 Files | daemon.json quyền 644 hoặc chặt hơn | **PASS** | /etc/docker/daemon.json mode=644 (yêu cầu 644 hoặc chặt hơn) | ☐ PASS ☐ FAIL ☐ N/A | |
| 4.1 | 4 Images | Container chạy bằng user không phải root | **FAIL** | 2/13 container đang chạy bằng root: boutique-cadvisor-1(uid=0, User=''), boutique-portainer-1(uid=0, User='') -> sửa: thêm USER <tên> vào Dockerfile hoặc chạy với --user | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.5 | 5 Runtime | Không dùng privileged container | **FAIL** | 1/13 container privileged: /boutique-cadvisor-1 -> sửa: tạo lại container KHÔNG dùng --privileged (privileged: false trong compose) | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.11 | 5 Runtime | Giới hạn bộ nhớ container | **FAIL** | 13/13 container không giới hạn bộ nhớ (Memory=0): boutique-frontend-1, boutique-checkoutservice-1, boutique-recommendationservice-1, boutique-cartservice-1, boutique-cadvisor-1, boutique-portainer-1, boutique-adservice-1, boutique-currencyservice-1, boutique-shippingservice-1, boutique-emailservice-1, boutique-paymentservice-1, boutique-productcatalogservice-1, boutique-redis-cart-1 -> sửa: chạy với --memory (vd --memory 256m) hoặc mem_limit trong compose | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.14 | 5 Runtime | Cổng bind vào interface cụ thể | **PASS** | mọi cổng công bố đều bind vào địa chỉ cụ thể: boutique-frontend-1 127.0.0.1:8088, boutique-cadvisor-1 127.0.0.1:8082, boutique-portainer-1 127.0.0.1:9000 | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.18 | 5 Runtime | Không cấp thiết bị host cho container | **MANUAL** | container có thiết bị host: boutique-cadvisor-1 /dev/kmsg:/dev/kmsg:rwm -> người kiểm tra xác nhận thiết bị có cần không và bỏ quyền 'm' nếu không cần | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.22 | 5 Runtime | Không tắt seccomp mặc định | **PASS** | engine: name=seccomp,profile=builtin; 13 container, không container nào tắt seccomp | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.25 | 5 Runtime | Container dùng cgroup mặc định | **PASS** | 13 container, tất cả CgroupParent rỗng (cgroup mặc định của docker) | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.27 | 5 Runtime | Container có health check | **FAIL** | không có HEALTHCHECK: boutique-frontend-1, boutique-checkoutservice-1, boutique-recommendationservice-1, boutique-cartservice-1, boutique-portainer-1, boutique-adservice-1, boutique-currencyservice-1, boutique-shippingservice-1, boutique-emailservice-1, boutique-paymentservice-1, boutique-productcatalogservice-1, boutique-redis-cart-1; có health: boutique-cadvisor-1(healthy) -> sửa: thêm HEALTHCHECK vào Dockerfile hoặc --health-cmd / healthcheck: trong compose | ☐ PASS ☐ FAIL ☐ N/A | |
| 5.32 | 5 Runtime (bổ sung) | Không mount docker.sock vào container | **FAIL** | 3 mount vi phạm / 13 container: /boutique-cadvisor-1 /:/rootfs (mount thư mục cha chứa docker.sock); /boutique-cadvisor-1 /var/run:/var/run (mount thư mục cha chứa docker.sock); /boutique-portainer-1 /var/run/docker.sock:/var/run/docker.sock (mount trực tiếp docker.sock) -> sửa: bỏ volume chứa docker.sock khỏi container | ☐ PASS ☐ FAIL ☐ N/A | |
