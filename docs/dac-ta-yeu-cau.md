# TÀI LIỆU ĐẶC TẢ YÊU CẦU VÀ PHẠM VI ĐỒ ÁN

> **Đề tài:** Xây dựng ứng dụng đa nền tảng quản lý và đặt sân thể thao bằng Flutter tích hợp AI thông minh
> **Sinh viên:** Đinh Ngọc Huy — MSV: 2251162033 — Lớp: 64HTTT1
> **GVHD:** TS. Đỗ Oanh Cường
> **Trường:** Đại học Thủy Lợi — Khoa Công nghệ Thông tin

Tài liệu mô tả đúng sản phẩm hiện có trong mã nguồn. Những phần dự kiến ban đầu nhưng chưa làm được liệt kê ở mục 6.

---

## 1. PHẠM VI ĐỀ TÀI

### 1.1 Mô tả tổng quan
Ứng dụng đặt sân thể thao (bản chính chạy trên web) (cầu lông, pickleball, bóng đá, tennis, bóng rổ), dữ liệu sân tập trung ở Hà Nội:
- **Khách hàng** tìm sân, xem lịch trống theo sân con và theo giờ, đặt sân và thanh toán bằng chuyển khoản VietQR; đơn tự xác nhận khi tiền về (qua SePay).
- **Chủ sân** quản lý cụm sân của mình và tự duyệt đơn đặt.
- **Quản trị viên** duyệt cụm sân đăng mới, theo dõi đơn, thanh toán, khách hàng, tin tức, thống kê và dự báo, cấu hình trợ lý AI.
- **Khách vãng lai** xem sân, bản đồ, trang Khám phá và hỏi trợ lý ảo.

### 1.2 Thành phần hệ thống

| Thành phần | Mô tả | Công nghệ |
|---|---|---|
| Ứng dụng | Toàn bộ giao diện và nghiệp vụ; bản chính chạy trong trình duyệt, cùng mã build được bản Android | Flutter / Dart |
| Cơ sở dữ liệu | Cloud Firestore, ứng dụng gọi REST API kèm ID token; luật bảo mật theo vai trò | Firestore REST, Security Rules |
| Xác thực | Firebase Authentication (email, mật khẩu); `users/{uid}` lưu hồ sơ và vai trò | Identity Toolkit REST |
| Chatbot | Truy xuất dữ liệu (lọc + BM25) rồi sinh câu trả lời | RAG + Gemini API |
| Dự báo | Số đơn theo ngày và tỷ lệ hủy | Hồi quy Poisson (IRLS, điều chuẩn L2) và logistic (L2) viết bằng Dart thuần |
| Thời tiết | Hiện tại, dự báo và lịch sử | Open-Meteo |
| Bản đồ | Vị trí cụm sân, đường đi từ chỗ khách tới sân | OpenStreetMap qua thư viện Leaflet; tính đường bằng OSRM trên dữ liệu OpenStreetMap (máy chủ công cộng); đều không cần khóa API |
| Triển khai | Trang web tĩnh | Firebase Hosting |
| Đối soát thanh toán | Nhận thông báo tiền về, xác nhận đơn | Webhook SePay + Cloudflare Worker (`sepay-webhook/`) |
| Script dữ liệu | Tin RSS, thời tiết, đơn mô phỏng, bảng huấn luyện | Python (`alobooking/tool/`) |

Sơ đồ: [kiến trúc](diagrams/kien-truc-he-thong.png), [use case](diagrams/use-case.png), [dữ liệu](diagrams/mo-hinh-du-lieu.png).

### 1.3 Các nhóm người dùng

| Vai trò | Cách xác định | Quyền chính |
|---|---|---|
| Khách vãng lai | Chưa đăng nhập hoặc vai trò `guest` | Xem, hỏi chatbot; không đặt sân |
| Khách hàng | `role = customer` | Đặt, thanh toán, đánh giá |
| Chủ sân | `role = owner`, sở hữu sân qua `ownerId` | Quản lý sân và đơn của sân mình |
| Quản trị viên | `role = admin` | Duyệt sân, theo dõi toàn hệ thống |

Vai trò chỉ lấy từ trường `role` đã lưu, không suy ra từ email.

---

## 2. YÊU CẦU CHỨC NĂNG

### 2.1 Danh sách use case

| Mã | Use case | Tác nhân |
|---|---|---|
| UC01 | Xem, tìm và lọc sân | Khách vãng lai, Khách hàng |
| UC02 | Xem bản đồ và trang Khám phá | Khách vãng lai, Khách hàng |
| UC03 | Hỏi chatbot trợ lý | Khách vãng lai, Khách hàng |
| UC04 | Đăng ký, đăng nhập | Khách vãng lai |
| UC05 | Đặt sân theo giờ | Khách hàng |
| UC06 | Thanh toán chuyển khoản VietQR | Khách hàng |
| UC07 | Xem lịch đã đặt | Khách hàng |
| UC08 | Đánh giá sân đã chơi | Khách hàng |
| UC09 | Đánh dấu yêu thích, nhận thông báo | Khách hàng |
| UC10 | Đăng ký, sửa, xóa cụm sân | Chủ sân |
| UC11 | Xác nhận, hủy, hoàn thành đơn | Chủ sân |
| UC12 | Xem doanh thu và khách quen | Chủ sân |
| UC13 | Duyệt cụm sân đăng mới | Quản trị viên |
| UC14 | Xem đơn, thanh toán, khách hàng | Quản trị viên |
| UC15 | Duyệt đơn của sân do hệ thống quản lý | Quản trị viên |
| UC16 | Đăng và quản lý tin tức | Quản trị viên |
| UC17 | Xem thống kê và dự báo số đơn | Quản trị viên |
| UC18 | Cấu hình trợ lý AI (chọn model Gemini) | Quản trị viên |

### 2.2 Quy tắc nghiệp vụ

**Đặt sân**
- Lịch hiển thị theo sân con và giờ từ 05:00 đến 24:00; ô giờ có trạng thái trống, đã đặt hoặc tạm khóa. Giờ đã qua trong ngày bị khóa.
- Số sân con mặc định theo môn khi chủ sân chưa khai báo: cầu lông 8, pickleball 6, bóng đá 4, tennis 4, bóng rổ 2.
- Ca giờ vàng 16:00 – 22:00 tính giá cao, giờ còn lại tính giá thấp trong khoảng giá chủ sân khai báo.
- Chống đặt trùng ở máy chủ: mỗi giờ của một sân con trong một ngày có một khóa `locks/{sân}_{ngày}_{sân con}_{giờ}`, ghi cùng lần với đơn và chỉ tạo được khi chưa tồn tại. Hai người đặt cùng giờ thì chỉ người ghi trước thành công, người sau bị từ chối cả đơn.
- Đặt nhiều sân con trong một lần cũng được cả hoặc không.
- Khách đặt trên ứng dụng được giữ chỗ **15 phút**: quá hạn chưa nhận được tiền thì máy nhận tự chuyển đơn sang "Đã hủy" và mở lại giờ (chạy 5 phút một lần). Đơn do quản trị viên nhập tại quầy không bị hạn này.
- Mã đơn là `BK` và 9 chữ số ngẫu nhiên.
- Trạng thái đơn: Chờ xác nhận → Đã xác nhận → Hoàn thành, hoặc Đã hủy ([sơ đồ](diagrams/trang-thai-don-dat.png)).
- Khách **không tự hủy** được đơn. Chỉ đơn đang chờ xác nhận mới hủy được trên ứng dụng, do chủ sân (hoặc quản trị viên với sân do hệ thống quản lý) thực hiện; đơn đã xác nhận không có nút hủy, sự cố và hoàn tiền xử lý ngoài ứng dụng. Hủy đơn thì khóa giữ giờ được gỡ.
- Đơn, dòng lịch bận, phiếu thu và khóa giữ giờ được ghi trong một lần (được cả hoặc không).
- Ô giờ đã đặt công khai ở collection `slots`, không có tên, số điện thoại hay số tiền.

**Bản đồ**
- Trang chi tiết sân và màn đặt lịch có nút "Chỉ đường" (trên điện thoại là biểu tượng chỉ đường). Bấm nút thì bản đồ mở chồng lên màn đang xem, phóng tới đúng cụm sân (mức phóng 16, ghim ở giữa), xin vị trí của khách rồi vẽ đường từ chỗ khách tới sân. Bảng ở cuối bản đồ hiện số km theo đường đi, thời gian ước tính, nút "Xem các bước đi" để mở danh sách từng bước rẽ bằng tiếng Việt, nút mở Google Maps để dẫn đường trực tiếp và nút tắt. Nút quay lại đưa khách về màn đặt lịch đang dở.
- Thẻ sân trên bản đồ và mỗi dòng trong danh sách bên cạnh bản đồ cũng có nút "Chỉ đường" cho từng sân.
- Danh sách từng bước: mỗi bước có biểu tượng hướng rẽ, câu chỉ dẫn và quãng đường đi tiếp sau đó, ví dụ "Rẽ phải vào Phố Kim Mã — 400 m", "Vào vòng xuyến, ra ở lối thứ 2 vào Đường Láng", bước đầu "Xuất phát, đi về hướng tây bắc…", bước cuối "Đã đến nơi, sân ở bên phải đường". Danh sách thu gọn sẵn, bấm "Xem các bước đi" để mở (cuộn riêng trong bảng). Bấm một bước thì bản đồ ghim chỗ rẽ đó bằng chấm vàng và phóng tới (mức 17). Mở hoặc đóng danh sách thì bản đồ thu phóng lại để đường đi không nằm dưới bảng. Lối ra vòng xuyến liền sau lối vào được gộp vào bước trước. Đường chim bay không có bước nào để liệt kê; bản đồ quá thấp (dưới 420 px) thì ẩn danh sách và chỉ giữ nút Google Maps.
- Đường đi lấy từ máy chủ định tuyến OSRM dùng dữ liệu OpenStreetMap (máy chủ công cộng, không cần khóa): thử `router.project-osrm.org` trước (chờ tối đa 9 giây), hỏng thì thử `routing.openstreetmap.de`, cả hai hỏng thì chỉ nối thẳng hai điểm và ghi rõ là đường chim bay. Lời gọi xin kèm các bước rẽ (`steps=true`); tên đường trong đó là dữ liệu từ bên ngoài nên chỉ được đưa vào trang bằng `textContent`. Chỉ hai cặp tọa độ (chỗ khách và chỗ sân) được gửi đi, không gửi tên sân hay tài khoản. Thời gian tính theo đường ô tô, chưa tính tắc đường nên chỉ là ước tính.
- Khách không cho trình duyệt dùng vị trí: bảng báo rõ lý do, thẻ sân vẫn mở, nút Google Maps vẫn dẫn đường được (Google tự lấy vị trí). Bấm "Chỉ đường" ở sân khác hoặc tắt giữa chừng thì kết quả của lần bấm cũ bị bỏ.
- Bản đồ là trang Leaflet nhúng trong khung iframe nên ứng dụng gửi các lệnh `FOCUS_VENUE` và `ROUTE_TO_VENUE` bằng `postMessage`. Trang bản đồ vẽ lại toàn bộ ghim mỗi lần nhận danh sách sân (việc đó đóng thẻ đang mở), nên ứng dụng chờ 500 ms sau lần gửi danh sách cuối rồi mới gửi lệnh phóng và lệnh vẽ đường. Khi có hai bản đồ xếp chồng (bản đồ → Đặt sân → Chỉ đường), chỉ bản mới nhất nhận và gửi thông điệp.
- Các nút này chỉ hiện trên bản web; bản Android chưa có bản đồ nên ẩn chúng.

**Tài khoản**
- Quên mật khẩu: Firebase Authentication gửi thư chứa đường dẫn đặt mật khẩu mới tới email đã đăng ký; ứng dụng không cho biết email đó có tài khoản hay không.

**Thanh toán**
- Chỉ chuyển khoản qua mã VietQR đúng số tiền, nội dung là mã đơn.
- Phiếu thu: Đang xử lý → Thành công hoặc Đã hoàn tiền.
- Tự xác nhận: SePay gửi webhook có chữ ký HMAC khi tiền về; máy nhận kiểm tra đúng tài khoản, đúng mã đơn trong nội dung, đủ số tiền, và số tiền trên đơn không thấp hơn bảng giá của sân rồi mới xác nhận. Máy nhận đăng nhập bằng tài khoản riêng chỉ được xác nhận đơn. Không đạt thì chủ sân xử lý thủ công.
- Màn thanh toán hỏi trạng thái đơn mỗi 4 giây (tối đa 15 phút giữ chỗ), được xác nhận thì báo thành công và chuyển sang lịch đã đặt.
- Hoàn tiền do chủ sân xử lý ngoài ứng dụng.

**Quản lý sân và duyệt**
- Cụm sân mới của chủ sân phải được quản trị viên duyệt mới hiển thị cho khách.
- Chủ sân chỉ sửa, xóa sân và duyệt đơn của sân có `ownerId` là mình; quản trị viên duyệt đơn của sân do hệ thống quản lý.

**Đánh giá**
- Chỉ khách có đơn "Đã xác nhận" hoặc "Hoàn thành" tại đúng sân đó mới viết được đánh giá, mỗi đơn một lần; luật Firestore kiểm tra, không chỉ giao diện.

**Chatbot và dự báo**
- Chatbot chỉ đọc sân đã duyệt, không phải sân minh họa; khi không gọi được Gemini thì trình bày trực tiếp dữ liệu đã truy xuất ([quy trình](diagrams/chatbot-rag.png)).
- Chatbot chỉ trả lời chuyện sân thể thao và đặt sân trên AloBooking. Câu hỏi được xếp phạm vi (về sân, chào hỏi, lạc đề) bằng luật và bằng Gemini; câu lạc đề nhận câu từ chối soạn sẵn, không tìm sân và không gọi Gemini để trả lời. Câu có chữ rõ về sân ("sân", "đặt lịch", "thanh toán"...) không bao giờ bị từ chối.
- Quản trị viên chọn model Gemini viết câu trả lời (danh sách lấy từ Google, có bí danh "-latest" luôn trỏ tới bản mới nhất), thử model trước khi lưu, chỉnh độ tự do, độ dài và hướng dẫn thêm, hoặc tắt Gemini. Model chọn lỗi thì chatbot chuyển sang các model mặc định; bước hiểu câu hỏi luôn dùng model mặc định. Cấu hình lưu ở `settings/chatbot`: ai cũng đọc, chỉ quản trị viên sửa, không chứa khóa API.
- Dự báo số đơn 7 ngày tới từ thứ trong tuần, ngày lễ và Tết, mùa, mưa, nhiệt độ; đánh giá bằng kiểm định chéo (MAE, RMSE, độ phủ 80%) so với "luôn đoán trung bình", "chỉ dùng giả định", "bằng cùng thứ tuần trước" và "trung bình 7 ngày trước" ([quy trình](diagrams/du-bao-so-don.png)).
- Dữ liệu mô phỏng luôn có nhãn và không ghi lên Firestore.

---

## 3. YÊU CẦU PHI CHỨC NĂNG

- **Hiệu năng:** để đỡ tốn lượt đọc Firestore (gói miễn phí có hạn mức mỗi ngày): danh sách sân lưu đệm 30 phút, lịch bận lưu đệm 2 phút và màn đặt sân chỉ hỏi ngày đang xem, đánh giá chỉ hỏi sân đang xem.
- **Bảo mật:** Firebase Authentication giữ mật khẩu; luật Firestore (`alobooking/firestore.rules`) phân quyền theo vai trò ở phía máy chủ, mặc định từ chối; khóa Gemini, khóa SePay và tài khoản nhận tiền nằm ngoài mã nguồn; bản web công khai không chứa khóa Gemini.
- **Khả dụng:** giao diện tiếng Việt, dùng được từ màn hình điện thoại đến máy tính. Trên web, tải lại trang vẫn giữ đăng nhập cho tới khi đăng xuất.
- **Tương thích:** trình duyệt hiện đại, đã kiểm thử trên Chrome. Bản Android (APK, build ngày 08/12/2026) đã chạy thử trên máy ảo Android 16 với bộ mô phỏng Firebase và dữ liệu mẫu: đăng nhập, xem sân, đặt sân đến màn thanh toán; chưa thử chuyển khoản thật trên Android.
- **Kiểm thử:** `flutter test`, `dart analyze --fatal-infos` (không còn vấn đề nào), kiểm thử máy nhận webhook, và trên bộ mô phỏng Firebase: kiểm thử luật bảo mật cùng luồng đăng ký, đặt, duyệt, hủy. Tất cả chạy trên GitHub Actions (`.github/workflows/ci.yml`).
- **Đánh giá trợ lý khi không có Gemini:** `test/data/chatbot_questions.json` gồm 49 câu dùng để chỉnh luật và 25 câu giữ riêng; một câu chỉ tính đúng khi mọi ý đều đúng. Ngày 30/11/2026: trước khi chỉnh đúng 39/49 và 18/25, sau khi chỉnh theo bộ thứ nhất đúng 49/49 và 19/25. Bộ câu do người phát triển tự viết, chưa phải câu của người dùng thật.
- **Kiểm thử tích hợp AI:** `test/integration/gemini_live_test.dart` gọi Gemini thật, tự bỏ qua khi không có khóa. Ngày 28/11/2026: ba model ưu tiên trả lời HTTP 200, model dự phòng cuối `gemini-flash-latest` quá 40 giây không trả lời.

---

## 4. MA TRẬN PHÂN QUYỀN (giao diện và luật Firestore)

| Chức năng | Khách vãng lai | Khách hàng | Chủ sân | Quản trị viên |
|---|:---:|:---:|:---:|:---:|
| Xem sân, bản đồ, Khám phá, chatbot | Có | Có | Có | Có |
| Đặt sân và thanh toán | Không | Có | Có | Có |
| Đánh giá sân đã chơi xong | Không | Có | Có | Có |
| Đăng ký, sửa, xóa sân | Không | Không | Sân của mình | Mọi sân |
| Duyệt cụm sân đăng mới | Không | Không | Không | Có |
| Xác nhận, hủy, hoàn thành đơn | Không | Không | Đơn sân của mình | Chỉ đơn sân hệ thống |
| Xem đơn, thanh toán, khách hàng | Không | Không | Của sân mình | Có |
| Đăng tin tức | Không | Không | Không | Có |
| Cấu hình trợ lý AI | Không | Không | Không | Có |
| Thống kê và dự báo toàn hệ thống | Không | Không | Doanh thu của mình | Có |

---

## 5. HẠN CHẾ ĐÃ BIẾT

- Một người vẫn có thể giữ nhiều chỗ liên tục (mỗi chỗ tự hết hạn sau 15 phút) vì chưa giới hạn số đơn đang chờ của một tài khoản.
- Đơn tạo trước khi có khóa giữ giờ không có khóa và không tự hết hạn.
- Trên bản web công khai, trợ lý chỉ gọi Gemini (qua cổng của máy nhận, bật từ 05/12/2026) khi khách đã đăng nhập; khách chưa đăng nhập nhận câu trả lời theo phương án dự phòng. Giới hạn 30 câu mỗi 10 phút được đếm riêng ở từng máy chủ của Cloudflare, nên chỉ chặn được lạm dụng thô.
- Lịch trống và khách quen vẫn đối chiếu sân theo tên.
- Bản Android chưa có bản đồ (các nút "Chỉ đường" bị ẩn ở đó), chưa chọn được ảnh và vị trí, và không nhớ đăng nhập sau khi đóng ứng dụng.
- Số đơn thật còn ít nên mô hình dự báo chưa chứng minh được hiệu quả trên dữ liệu thật. Kết quả trên dữ liệu mô phỏng chỉ cho thấy mô hình tìm lại được các quy luật đã gài.
- Chưa có cổng thanh toán; việc đối soát tự động dựa vào webhook của SePay.

## 6. CHƯA THỰC HIỆN (hướng phát triển)

- Hoàn thiện bản Android (bản đồ, nhớ đăng nhập, chọn ảnh, vị trí) và thử chuyển khoản thật trên điện thoại; bản iOS chưa build.
- Gợi ý sân và khung giờ cá nhân hóa theo lịch sử người dùng.
- Dự báo theo khung giờ và loại sân; so sánh thêm các thuật toán dự báo khác.
- Cập nhật thông tin cá nhân, thanh toán tại sân, đặt cố định theo tháng.
- Thống kê tỷ lệ sử dụng từng sân, khung giờ thấp điểm.
- Thông báo đẩy, lưu trữ ảnh thật của từng sân.
