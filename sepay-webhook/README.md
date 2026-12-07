# Máy nhận: xác nhận đơn qua SePay, hủy đơn quá hạn giữ chỗ

Máy nhận (Cloudflare Worker, gói miễn phí, không cần thẻ) cho webhook của SePay:

1. SePay báo có tiền vào tài khoản đã liên kết.
2. Worker kiểm tra chữ ký, đúng tài khoản, đọc mã đơn trong nội dung chuyển khoản (`BK123456`) và so số tiền.
3. Đủ tiền thì đơn chuyển "Đã xác nhận", phiếu thu chuyển "Thành công".
4. Ứng dụng đang mở hộp QR thấy đơn đã xác nhận thì hiện dấu tích xanh và chuyển sang lịch đã đặt.

Chuyển thiếu tiền, sai mã, đơn đã hủy, số tiền trên đơn thấp hơn bảng giá của sân, hoặc đơn không còn giữ đủ khóa giờ thì không đổi gì; chủ sân xử lý thủ công.

## Hủy đơn quá hạn giữ chỗ

Cứ 5 phút (`crons` trong `wrangler.toml`), máy nhận tìm đơn khách đặt còn "Chờ xác nhận" quá 15 phút kể từ lúc tạo, chuyển sang "Đã hủy", cập nhật lịch bận và gỡ khóa giữ giờ. Việc này cần tài khoản máy nhận (`BOT_EMAIL`).

## Cổng gọi Gemini

Đường dẫn `/gemini` gọi Gemini thay cho trình duyệt để khóa không nằm trong bản web: chỉ nhận người đã đăng nhập, tối đa 30 yêu cầu mỗi 10 phút một người. `POST /gemini?model=...` hỏi một model; `GET /gemini` trả danh sách model cho mục "Trợ lý AI" của trang quản trị. Muốn bật:

```
wrangler secret put GEMINI_API_KEY      # khóa Gemini mới, chỉ lưu ở Cloudflare
wrangler deploy
```

rồi build web thêm `--dart-define=GEMINI_PROXY_URL=https://alobooking-sepay.<tên>.workers.dev` (không ghi đuôi `/gemini`, ứng dụng tự thêm). Chưa đặt khóa thì đường dẫn trả 503 và trợ lý dùng phương án dự phòng.

Máy nhận được đặt chạy ở Mỹ (`[placement]` trong `wrangler.toml`): khách ở Việt Nam thường vào trạm Cloudflare ở Hồng Kông, nơi Gemini từ chối yêu cầu ("User location is not supported").

## Cài đặt (làm một lần)

```
npm install -g wrangler
wrangler login                      # mở trình duyệt, đăng nhập hoặc tạo tài khoản Cloudflare
cd sepay-webhook
wrangler deploy                     # in ra địa chỉ dạng https://alobooking-sepay.<tên>.workers.dev
wrangler secret put ACCOUNT_NUMBER      # số tài khoản đã liên kết SePay
wrangler secret put SEPAY_HMAC_SECRET   # khóa bí mật của webhook trên SePay
wrangler secret put BOT_EMAIL           # tài khoản riêng của máy nhận (vai trò "webhook")
wrangler secret put BOT_PASSWORD
wrangler secret put FIREBASE_API_KEY    # khóa web của dự án Firebase
```

Tài khoản máy nhận do `alobooking/tool/migrate_to_auth.py accounts` tạo. Luật Firestore chỉ cho tài khoản này chuyển đơn đang chờ sang đã xác nhận (phiếu thu sang thành công), hủy đơn đang chờ giữ chỗ và gỡ khóa giờ của đơn đã hủy.

Trên my.sepay.vn:

- **Tích hợp WebHooks → Thêm webhook:** sự kiện "Có tiền vào", địa chỉ là địa chỉ worker ở trên, định dạng **JSON**, chứng thực **HMAC-SHA256** (dùng đúng khóa đã nhập ở `SEPAY_HMAC_SECRET`), bật "Tự động gửi lại khi server trả lỗi", chọn tài khoản MB đã liên kết.
- **Cấu hình công ty → Cấu hình chung → Cấu trúc mã thanh toán:** thêm tiền tố `BK`, hậu tố 6 đến 10 chữ số (không bắt buộc, worker tự đọc được nội dung).

Nếu dùng kiểu API Key thay cho HMAC thì đặt `SEPAY_API_KEY` và **không** đặt `SEPAY_HMAC_SECRET`.

## Theo dõi và kiểm thử

```
npm test            # kiểm thử, không cần mạng
wrangler tail       # xem nhật ký khi có giao dịch
```

## Giới hạn

Máy nhận tin vào webhook có chữ ký của SePay. Giá được đối chiếu theo bảng giá hiện tại của sân: chủ sân đổi giá giữa lúc đặt và lúc chuyển tiền thì đơn phải xác nhận tay.
