# Google Online Boutique trên Docker Engine lab

Đây là ứng dụng mẫu [microservices-demo](https://github.com/GoogleCloudPlatform/microservices-demo) của Google (giấy phép Apache-2.0): một cửa hàng online gồm 11 microservice viết bằng Go, Node.js, Python, .NET và Java, giao tiếp với nhau qua gRPC, cộng thêm Redis để lưu giỏ hàng.

Bản gốc của Google chạy trên Kubernetes. Thư mục này chuyển cấu hình đó sang Docker Compose, dùng nguyên các image dựng sẵn của Google, và giữ nguyên các thiết lập bảo mật của bản gốc:

- chạy bằng user 1000 (không phải root);
- hệ thống file gốc chỉ đọc;
- bỏ hết capability (`cap_drop: ALL`);
- bật `no-new-privileges`.

```bash
sudo ./lab/boutique/up.sh                     # chạy cửa hàng
sudo ./lab/boutique/up.sh --load              # thêm giả lập khách hàng mua sắm
sudo ./lab/boutique/up.sh --insecure          # thêm portainer (5.32) + cadvisor (5.5)
sudo ./lab/boutique/status.sh                 # bảng cấu hình bảo mật từng container
sudo ./lab/boutique/down.sh                   # dừng tất cả
```

Mở cửa hàng tại http://localhost:8088. Có thể đổi port trong file `.env`.

Nếu trình duyệt Windows không vào được, đổi `BIND_IP=0.0.0.0` trong `.env` rồi chạy lại `up.sh`.

Không nên chạy song song với `lab/webapp` khi bật `--insecure`, vì cả hai cùng dùng port 9000 và 8082.
