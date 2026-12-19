# Fruitables Web App — Website Bán Nông Sản Sạch Ứng Dụng AI

> **Đồ án chuyên ngành Công nghệ phần mềm — Đề tài 26**  
> **Đơn vị:** Khoa Công nghệ Thông tin, Trường Đại học Công nghệ Đông Á (EAUT)  
> **Giảng viên hướng dẫn:** ThS. Lê Tuấn Anh  
> **Thực hiện:** Nhóm 2 — Nguyễn Kim Thành (DCCNTT14.7)

**Fruitables Web App** là hệ thống thương mại điện tử chuyên biệt cho ngành hàng trái cây tươi và nông sản sạch, xây dựng trên nền tảng **Java 21 Servlet / JSP** theo kiến trúc **MVC phân tầng**, kết nối **MySQL 8.0** qua **HikariCP**. Hệ thống khép kín quy trình vận hành giữa 3 phân hệ (**Khách hàng**, **Quản trị viên / Nhân viên bán hàng**, **Nhân viên giao vận**) và tích hợp **Google Gemini AI** kèm cơ chế bảo vệ tải cao, thanh toán **VNPay / MoMo / COD**, tính phí vận chuyển theo khoảng cách **Haversine** và đặc tính hàng tươi sống.

---

## Mục lục

- [1. Bối cảnh thực tế & Lý do chọn đề tài](#1-bối-cảnh-thực-tế--lý-do-chọn-đề-tài)
- [2. Vấn đề cần giải quyết & Mục tiêu đề tài](#2-vấn-đề-cần-giải-quyết--mục-tiêu-đề-tài)
- [3. Đối tượng & Phạm vi thực hiện](#3-đối-tượng--phạm-vi-thực-hiện)
- [4. Công nghệ & Thư viện sử dụng](#4-công-nghệ--thư-viện-sử-dụng)
- [5. Kiến trúc hệ thống & Giải pháp kỹ thuật nổi bật](#5-kiến-trúc-hệ-thống--giải-pháp-kỹ-thuật-nổi-bật)
- [6. Phân quyền hệ thống (RBAC)](#6-phân-quyền-hệ-thống-rbac)
- [7. Chi tiết tính năng & Endpoints](#7-chi-tiết-tính-năng--endpoints)
- [8. Thiết kế cơ sở dữ liệu (MySQL)](#8-thiết-kế-cơ-sở-dữ-liệu-mysql)
- [9. Cấu trúc thư mục dự án](#9-cấu-trúc-thư-mục-dự-án)
- [10. Hướng dẫn cài đặt & Khởi chạy](#10-hướng-dẫn-cài-đặt--khởi-chạy)
- [11. Lưu ý & Xử lý lỗi thường gặp](#11-lưu-ý--xử-lý-lỗi-thường-gặp)
- [12. Hạn chế hiện tại & Hướng phát triển](#12-hạn-chế-hiện-tại--hướng-phát-triển)

---

## 1. Bối cảnh thực tế & Lý do chọn đề tài

Trong những năm gần đây, hành vi tiêu dùng thực phẩm sạch, trái cây tươi và nông sản đạt chuẩn an toàn (như **VietGAP**, **GlobalGAP**) tại Việt Nam đang chuyển dịch mạnh mẽ từ mua sắm truyền thống sang thương mại điện tử. Tuy nhiên, kinh doanh nông sản tươi trực tuyến có nhiều đặc thù khắt khe hơn so với hàng tiêu dùng thông thường:

- **Vòng đời bảo quản ngắn & dễ hư hao:** Hoa quả tươi dễ dập nát hoặc suy giảm chất lượng trong quá trình lưu kho và vận chuyển nếu không kiểm soát chặt chẽ thời gian xuất bán, nhiệt độ bảo quản lạnh và tốc độ giao nhận.
- **Vận hành rời rạc giữa bán hàng và kho bãi:** Nhiều cửa hàng vẫn tách rời giữa kênh bán online và quản lý tồn kho thủ công, dẫn tới tồn đọng hàng cận hạn, thất thoát vốn đầu tư hoặc giao nhầm/thiếu sản phẩm.
- **Thiếu tư vấn tức thời 24/7 cho khách mua từ xa:** Người tiêu dùng nông sản online thường cần giải đáp về độ chín, cách bảo quản, giá trị dinh dưỡng, cách nhận biết hoa quả tươi và phối giỏ quà biếu theo ngân sách. Đội ngũ CSKH khó đáp ứng liên tục ngoài giờ hành chính với lượng câu hỏi lặp lại lớn.
- **Khó minh bạch dòng tiền thu hộ (COD):** Khi giao hàng thu tiền hộ, nhiều cửa hàng thiếu cơ chế phân tách rõ ràng giữa tiền mặt tài xế thu trực tiếp và tiền chuyển khoản, gây khó khăn khi đối soát công nợ cuối ngày.

Xuất phát từ những điểm nghẽn thực tế đó, đề tài **"Xây dựng Website bán nông sản Fruitables ứng dụng AI"** được lựa chọn nhằm xây dựng một nền tảng thương mại điện tử hoàn chỉnh, kết hợp chặt chẽ giữa **nghiệp vụ bán lẻ nông sản đặc thù**, **quản trị kho vận & đối soát minh bạch**, và **trợ lý trí tuệ nhân tạo chịu tải cao**.

---

## 2. Vấn đề cần giải quyết & Mục tiêu đề tài

### 2.1. Bốn bài toán thực tế trọng tâm

| STT | Vấn đề thực tế | Giải pháp trong Fruitables Web App |
|---|---|---|
| **1** | **Cá nhân hóa mua sắm & đánh giá chất lượng từ xa** | Tích hợp công cụ **tự thiết kế giỏ quà trái cây** theo ngân sách/sở thích (`/gift-basket-builder`), hiển thị truy xuất nguồn gốc sản phẩm, cùng **trợ lý AI** tư vấn sản phẩm và hỗ trợ đánh giá độ tươi qua hình ảnh. |
| **2** | **Kiểm soát tồn kho cận hạn & giảm thất thoát nông sản** | Quản lý phiếu nhập kho & nhà cung cấp đồng bộ với tồn kho thực tế; tích hợp **AI Inventory Agent** (`/admin/inventory-agent`) phân tích số liệu DB (tồn kho, tốc độ tiêu thụ) để gợi ý xả hàng giảm giá kịp thời, thu hồi vốn trước khi hư hỏng. |
| **3** | **Tối ưu giao nhận đa phương thức & minh bạch dòng tiền** | Tự động tính cước theo khoảng cách **Haversine** kết hợp đặc tính hàng hóa (khối lượng, bảo quản lạnh `COLD_CHAIN`, hàng dễ vỡ `FRAGILE_GIFT`); thanh toán bảo mật **VNPay Sandbox** (`HmacSHA512`), **MoMo QR** và **COD**; phân tách rõ 3 hình thức đối soát công nợ Shipper (`CASH`, `BANK_TRANSFER`, `SHOP_QR`). |
| **4** | **Tính sẵn sàng cao khi tích hợp dịch vụ AI bên ngoài** | Bảo vệ máy chủ Tomcat trước độ trễ mạng và lỗi `429 Too Many Requests` của LLM bằng **kiến trúc phòng vệ đa tầng**: xoay vòng nhiều API Key + cooldown 60s, fallback model, **Rate Limiter**, **LRU Cache** (tối đa 500 mục, TTL 12 giờ) và **Circuit Breaker** (ngắt mạch 45s). |

### 2.2. Mục tiêu đề tài
- **Về nghiệp vụ:** Xây dựng hoàn chỉnh 3 phân hệ (**Khách hàng**, **Quản trị / Bán hàng**, **Shipper**), khép kín quy trình từ duyệt sản phẩm, đặt hàng, thanh toán, điều phối giao vận, đối soát COD đến chăm sóc sau bán & xử lý khiếu nại.
- **Về kỹ thuật:** Áp dụng kiến trúc phân tầng MVC + DAO chuẩn hóa trên Java Servlet/JSP, đảm bảo an toàn giao dịch, tối ưu hiệu năng kết nối DB bằng HikariCP, phân quyền RBAC chặt chẽ theo từng request và duy trì tính ổn định của ứng dụng khi dịch vụ AI quá tải.

---

## 3. Đối tượng & Phạm vi thực hiện

- **Đối tượng nghiên cứu:**
  - *Nghiệp vụ:* Quy trình bán lẻ nông sản trực tuyến, thiết kế giỏ quà theo yêu cầu, chính sách vận chuyển hàng tươi sống, quy trình nhập/xuất kho, đối soát công nợ giao vận và xử lý khiếu nại sau bán.
  - *Công nghệ:* Kiến trúc Java Web MVC/DAO, HikariCP, Servlet Filter Chain, thuật toán Haversine, giao thức thanh toán điện tử VNPay (`HmacSHA512`), JavaMail OTP và kỹ thuật bảo vệ tải cao khi gọi Google Gemini API.
- **Phạm vi triển khai:**
  - Mô hình cửa hàng nông sản sạch với **kho trung tâm đặt tại Đường Trịnh Văn Bô, Nam Từ Liêm, Hà Nội**, hỗ trợ giao hỏa tốc nội thành và vận chuyển liên tỉnh trên toàn quốc.
  - Dữ liệu mẫu của đề tài phục vụ kiểm thử và phân tích thống kê bao gồm các danh mục nông sản, sản phẩm, nhà cung cấp, phiếu nhập, tài khoản đại diện 4 vai trò và đơn hàng lịch sử.

---

## 4. Công nghệ & Thư viện sử dụng

| Thành phần | Công nghệ / Phiên bản | Vai trò |
|---|---|---|
| **Ngôn ngữ & Build** | Java 21, Maven (`war`) | Biên dịch và đóng gói ứng dụng Web |
| **Web Container** | Apache Tomcat 9.x | Chạy Servlet 4.0.1 / JSP 2.3.3 (`javax.servlet`) |
| **Giao diện (View)** | JSP, JSTL 1.2, HTML5, CSS3, JavaScript, AJAX | Render giao diện phía server và cập nhật dữ liệu động |
| **Cơ sở dữ liệu** | MySQL 8.x (`mysql-connector-java` 8.0.33) | Lưu trữ dữ liệu nghiệp vụ (`utf8mb4_unicode_ci`) |
| **Connection Pool** | HikariCP 5.0.1 | Quản lý pool kết nối DB hiệu năng cao |
| **JSON** | Gson 2.10.1 | Parse/Serialize JSON cho API nội bộ & Gemini AI |
| **Xuất PDF** | iTextPDF 5.5.13.3 | Tạo và tải hóa đơn đơn hàng dạng PDF |
| **Xuất Excel** | Apache POI 5.2.5 (`poi`, `poi-ooxml`) | Xuất báo cáo thống kê Dashboard ra file `.xlsx` |
| **Gửi Email** | JavaMail (`javax.mail`) 1.6.2 | Gửi mã OTP đăng ký / đặt lại mật khẩu và thông báo |
| **AI Assistant** | Google Gemini API | Chatbot tư vấn khách hàng, sinh nội dung sản phẩm & AI phân tích tồn kho |
| **Thanh toán** | VNPay Sandbox (`HmacSHA512`), MoMo QR P2P, COD | Thanh toán trực tuyến, IPN và đối soát công nợ |

---

## 5. Kiến trúc hệ thống & Giải pháp kỹ thuật nổi bật

### 5.1. Mô hình MVC phân tầng
```text
Browser / AJAX Client
   │
   ▼
Filter Chain (UTF8EncodingFilter ─▶ ActiveUserFilter ─▶ Admin/Shipper/Auth Filter)
   │
   ▼
Controller (@WebServlet: web / admin / shipper / api)
   │
   ▼
Service Layer (Business Logic, AI Orchestration, Email, Validation)
   │
   ▼
DAO Layer (GenericDAO / AbstractDAO + HikariCP Connection Pool) ──▶ Mapper (ResultSet ─▶ Entity)
   │
   ▼
MySQL Database (fruitables_db)
```

### 5.2. Quy tắc tính phí vận chuyển theo Haversine & đặc tính nông sản (`DistanceAndShippingUtil`)
Kho trung tâm đặt tại tọa độ `21.0381, 105.7468` (*Đường Trịnh Văn Bô, Nam Từ Liêm, Hà Nội*). Thuật toán hoạt động theo 2 bước:
1. **Xác định khoảng cách:** Ưu tiên bảng cự ly chuẩn cho **30 quận/huyện/thị xã Hà Nội**. Với địa chỉ ngoài nội thành / 63 tỉnh thành, áp dụng công thức **Haversine** (`R = 6.371 km`) nhân hệ số uốn lượn đường bộ theo vùng:
   - `1.22`: cự ly gần lân cận Hà Nội
   - `1.24`: liên tỉnh đồng bằng / trung du (`> 60 km`)
   - `1.26`: tuyến miền Trung (`> 300 km`)
   - `1.42`: tuyến đường dài Bắc – Nam (`> 900 km`)
   - `1.45`: các tỉnh miền núi phía Bắc địa hình đèo dốc
2. **Biểu phí lũy tiến liên tục & phụ phí đặc thù nông sản:**

| Thành phần | Điều kiện áp dụng | Công thức tính |
|---|---|---|
| **Cước cơ bản (0 – 3 km)** | `d <= 3 km` | `15.000đ` |
| **Cước cơ bản (3 – 15 km)** | `3 < d <= 15 km` | `15.000đ + (d - 3) × 4.000đ` *(mốc 15 km = 63.000đ)* |
| **Cước cơ bản (15 – 50 km)** | `15 < d <= 50 km` | `63.000đ + (d - 15) × 1.800đ` *(mốc 50 km = 126.000đ)* |
| **Cước cơ bản (50 – 300 km)** | `50 < d <= 300 km` | `126.000đ + (d - 50) × 350đ` *(mốc 300 km = 213.500đ)* |
| **Cước đường dài (> 300 km)** | `d > 300 km` | `213.500đ + min(186.500đ, (d - 300) × 120đ)` *(trần 400.000đ)* |
| **Phụ phí khối lượng** | Tổng khối lượng `> 5.000g` | Làm tròn lên mỗi kg vượt ngưỡng × `5.000đ/kg` |
| **Phụ phí bảo quản lạnh** | Đơn có hàng `COLD_CHAIN` | `+10.000đ` (đá gel / thùng giữ nhiệt) |
| **Phụ phí hàng dễ vỡ** | Đơn có hàng `FRAGILE_GIFT` | `+20.000đ` (chèn lót chống sốc giỏ quà) |
| **Hỗ trợ phí vận chuyển** | Tiền hàng `>= 500.000đ` và `d <= 15 km` | Giảm tối đa `30.000đ` trên phí vận chuyển |

### 5.3. Cơ chế bảo vệ tải cao cho AI (`GeminiConfigUtil`, `GeminiServiceImpl`, `AICircuitBreaker`, `ChatRateLimiter`)
- **Xoay vòng đa API Key:** Hỗ trợ nạp nhiều key qua biến môi trường `GEMINI_API_KEYS` hoặc `gemini.properties`; key gặp lỗi `429` tự động vào trạng thái cooldown **60 giây**.
- **Fallback Model:** Tự động chuyển đổi sang danh sách model dự phòng (`gemini-flash-lite-latest`, `gemini-3.5-flash-lite`, `gemini-3.1-flash-lite`, ...).
- **LRU Cache trong bộ nhớ (`RESPONSE_CACHE`):** Giới hạn **500 mục**, TTL **12 giờ** giúp trả lời tức thì câu hỏi lặp lại và giảm quota gọi API; có cache riêng (`PRODUCT_AI_CACHE`) cho các tác vụ sinh mô tả, FAQ, phân tích đánh giá và kiểm kê kho.
- **Circuit Breaker (`AICircuitBreaker`):** 3 trạng thái `CLOSED` → `OPEN` (sau **4 lỗi liên tiếp**, giữ ngắt mạch **45 giây**, fast-fail 0ms) → `HALF_OPEN` (thử nghiệm 1 request phục hồi).
- **Rate Limiter (`ChatRateLimiter`):** Giới hạn tần suất gửi yêu cầu để chống spam và quá tải server.

### 5.4. Giám sát phiên, kết nối DB & bảo mật
- **HikariCP (`DBConnectionUtil`):** Bật `cachePrepStmts=true`, `prepStmtCacheSize=250`, cấu hình linh hoạt từ `application.properties`.
- **Giám sát online & khóa tài khoản tức thì (`ActiveUserFilter`, `OnlineUserTracker`, `SessionTimeoutListener`):** Đồng bộ trạng thái người dùng từ DB mỗi 15 giây (hoặc ngay lập tức trên `/admin/*`, `/shipper/*`); nếu tài khoản bị chuyển sang `LOCKED`, `BANNED` hoặc `INACTIVE`, hệ thống lập tức hủy session / trả mã `401` cho AJAX API.
- **Bảo mật dữ liệu:** Băm mật khẩu **SHA-256** (`SecurityUtil`); xác thực chữ ký **HmacSHA512** trên cả Return URL và IPN của VNPay; xác thực OTP qua email khi đăng ký và đặt lại mật khẩu.

---

## 6. Phân quyền hệ thống (RBAC)

Phân quyền được kiểm soát bằng bảng `roles` và chuỗi WebFilter (`AdminAuthorizationFilter`, `ShipperAuthorizationFilter`, `AuthorizationFilter`):

| `role_id` | Mã vai trò | Mô tả | Phạm vi truy cập |
|---|---|---|---|
| `1` | `SUPER_ADMIN` | Quản trị viên cấp cao nhất | Toàn quyền khu vực khách hàng, `/admin/*` và `/shipper/*` |
| `2` | `SALE` | Nhân viên bán hàng / Duyệt đơn | Khu vực khách hàng và trang quản trị `/admin/*` |
| `3` | `USER` | Khách hàng đã đăng ký | Mua sắm, giỏ hàng, thanh toán, lịch sử đơn, vòng quay, hồ sơ |
| `4` | `SHIPPER` | Nhân viên giao hàng | Cổng giao hàng `/shipper/*` và xử lý đơn giao vận |
| *Guest* | Khách vãng lai | Chưa đăng nhập | Xem sản phẩm, giỏ hàng, đặt hàng (`/checkout`), tra cứu đơn (`/guest-tracking`) |

---

## 7. Chi tiết tính năng & Endpoints

### 7.1. Phân hệ Khách hàng (`controller.web`)

| Nhóm chức năng | URL Endpoint | Servlet | Mô tả |
|---|---|---|---|
| **Trang chủ & Cửa hàng** | `/home`, `/trang-chu`, `/shop`, `/product-detail` | `HomeServlet`, `ShopServlet`, `ProductDetailServlet` | Sản phẩm nổi bật, lọc/tìm kiếm đa tiêu chí, chi tiết sản phẩm, truy xuất nguồn gốc & đánh giá |
| **Xác thực & Tài khoản** | `/login`, `/register`, `/verify-otp`, `/logout`, `/forgot-password`, `/reset-password`, `/profile` | `LoginServlet`, `RegisterServlet`, `VerifyOtpServlet`, `LogoutServlet`, `ForgotPasswordServlet`, `ResetPasswordServlet`, `ProfileServlet` | Đăng nhập, đăng ký, xác thực OTP qua email, khôi phục mật khẩu, hồ sơ cá nhân & sổ địa chỉ |
| **Giỏ hàng & Tiện ích** | `/cart`, `/apply-coupon`, `/promotions`, `/gift-basket-builder`, `/lucky-spin` | `CartServlet`, `ApplyCouponServlet`, `PromotionServlet`, `GiftBasketServlet`, `LuckySpinServlet` | Giỏ hàng, mã giảm giá, khuyến mãi, tự chọn giỏ quà trái cây, vòng quay may mắn tích điểm/voucher |
| **Đặt hàng & Thanh toán** | `/checkout`, `/create-vnpay-payment`, `/vnpay-return`, `/vnpay-ipn`, `/mock-payment`, `/momo-payment`, `/momo-return` | `CheckoutServlet`, `CreateVnPayPaymentServlet`, `VnPayReturnServlet`, `RealVnPayIPNServlet`, `MockVnPayServlet`, `MomoPaymentServlet`, `MomoReturnServlet` | Đặt hàng cho thành viên & khách vãng lai; thanh toán COD, VNPay Sandbox, Mock VNPay, MoMo QR |
| **Hậu mãi & Khiếu nại** | `/order-history`, `/guest-tracking`, `/order/cancel`, `/order/claim`, `/submit-review` | `OrderHistoryServlet`, `GuestOrderTrackingServlet`, `CancelOrderServlet`, `OrderClaimServlet`, `ReviewServlet` | Lịch sử đơn, tra cứu đơn vãng lai, hủy đơn kèm lý do, khiếu nại đơn hàng và gửi đánh giá |

### 7.2. Phân hệ Quản trị (`controller.admin`)

| Nhóm chức năng | URL Endpoint | Servlet | Mô tả |
|---|---|---|---|
| **Dashboard & Báo cáo** | `/admin/dashboard`, `/admin/dashboard/export-excel` | `AdminDashboardServlet`, `AdminExportExcelServlet` | Thống kê doanh thu, chi phí, lợi nhuận gộp, KPI so sánh, xuất báo cáo Excel `.xlsx` |
| **Sản phẩm & Danh mục** | `/admin/products`, `/admin/products/add`, `/admin/products/edit`, `/admin/products/delete`, `/admin/products/toggle-status`, `/admin/categories`, `/admin/categories/add`, `/admin/categories/edit` | `ProductManageServlet`, `ProductUploadServlet`, `ProductEditServlet`, `CategoryManageServlet` | CRUD sản phẩm, upload ảnh, bật/tắt trạng thái, quản lý danh mục & thuế suất |
| **Kho & Nhà cung cấp** | `/admin/inventory`, `/admin/inventory/create`, `/admin/inventory/detail`, `/admin/inventory/quick-product`, `/admin/suppliers` | `InventoryManageServlet` | Phiếu nhập kho, chi tiết lô nhập, thêm nhanh sản phẩm khi nhập, danh sách nhà cung cấp |
| **AI Quản trị & Xả kho** | `/admin/inventory-agent`, `/api/inventory-agent` | `AdminInventoryAgentServlet` | Trợ lý AI phân tích tồn kho từ DB và đề xuất xả hàng / nhập hàng |
| **Đơn hàng & Điều phối** | `/admin/orders`, `/admin/orders/dispatch`, `/admin/orders/export-invoice`, `/admin/delivery-failures`, `/admin/claims` | `OrderManageServlet`, `AdminDispatchServlet`, `ExportInvoiceServlet`, `AdminDeliveryFailuresServlet`, `AdminClaimManageServlet` | Duyệt đơn, điều phối Shipper, xuất hóa đơn PDF, xử lý giao thất bại & khiếu nại |
| **Khuyến mãi & CSKH** | `/admin/coupons`, `/admin/coupons/add`, `/admin/coupons/edit`, `/admin/coupons/toggle-status`, `/admin/coupons/hard-delete`, `/admin/lucky-spin`, `/admin/reviews`, `/admin/chat` | `CouponManageServlet`, `CouponEditServlet`, `CouponActionServlet`, `AdminLuckySpinServlet`, `AdminReviewManageServlet`, `AdminChatServlet` | Quản lý mã giảm giá, phần thưởng vòng quay, kiểm duyệt đánh giá và chat CSKH |
| **Người dùng & Hệ thống** | `/admin/users`, `/admin/users/stats`, `/admin/users/detail`, `/admin/customers`, `/admin/employees`, `/admin/device-preview` | `UserManageServlet`, `AdminCustomerServlet`, `AdminEmployeeServlet`, `AdminDevicePreviewServlet` | Quản lý khách hàng, nhân viên, phân quyền RBAC, xem thống kê & xem trước đa thiết bị |

### 7.3. Phân hệ Shipper (`controller.shipper`)

| URL Endpoint | Servlet | Mô tả |
|---|---|---|
| `/shipper/portal`, `/shipper/my-orders` | `ShipperPortalServlet` | Xem đơn được phân công, cập nhật trạng thái giao và đối soát COD (`CASH`, `BANK_TRANSFER`, `SHOP_QR`) |
| `/shipper/failures` | `AdminDeliveryFailuresServlet` | Theo dõi và xử lý đơn giao hàng không thành công |

### 7.4. API nội bộ (`controller.api`)

| URL Endpoint | Servlet | Chức năng |
|---|---|---|
| `/api/add-to-cart` | `AddToCartAPIServlet` | Thêm sản phẩm vào giỏ hàng qua AJAX |
| `/api/search-products` | `SearchProductAPIServlet` | Tìm kiếm sản phẩm tức thì |
| `/api/calculate-shipping` | `CalculateShippingAPIServlet` | Tính phí vận chuyển theo cự ly & đặc tính hàng |
| `/api/coupon` | `CouponAPIServlet` | Kiểm tra & đánh giá điều kiện áp dụng mã giảm giá |
| `/api/user-addresses` | `UserAddressAPIServlet` | CRUD sổ địa chỉ giao hàng |
| `/api/lucky-spin` | `LuckySpinAPIServlet` | Quay thưởng vòng quay may mắn & đồng bộ ví thưởng |
| `/api/ai-chat` | `AIChatAPIServlet` | Chatbot AI hỗ trợ khách hàng |
| `/api/admin/ai-assistant`, `/api/admin/product-ai` | `AdminAIChatAPIServlet`, `AdminProductAIApiServlet` | Trợ lý AI quản trị & hỗ trợ biên tập nội dung sản phẩm |
| `/api/chat` | `ChatAPIServlet` | Chat trực tuyến giữa khách hàng và CSKH |
| `/api/notifications` | `NotificationAPIServlet` | Lấy và đánh dấu đã đọc thông báo |
| `/api/link-email` | `LinkEmailAPIServlet` | Liên kết email tài khoản |
| `/api/presence/ping`, `/api/presence/status` | `PresenceAPIServlet` | Heartbeat duy trì & kiểm tra trạng thái online |
| `/api/dashboard-overview`, `/api/chart-data`, `/api/order-status-data`, `/api/category-distribution`, `/api/category-products`, `/api/payment-distribution`, `/api/top-products`, `/api/order-trends`, `/api/shipper-performance`, `/api/delivery-slots`, `/api/shipper-failure-stats`, `/api/customer-engagement` | `ChartDataAPIServlet` | Dữ liệu JSON cho toàn bộ biểu đồ thống kê Admin Dashboard |

---

## 8. Thiết kế cơ sở dữ liệu (MySQL)

Cơ sở dữ liệu `fruitables_db` gồm **21 bảng** trong bản dump gốc (và **2 bảng mở rộng** từ script `lucky_spin_migration.sql`, tổng cộng **23 bảng**):

| Nhóm dữ liệu | Tên bảng | Mô tả |
|---|---|---|
| **Tài khoản & Phân quyền** | `roles`, `users`, `user_addresses`, `notifications`, `chat_messages` | Vai trò RBAC, thông tin tài khoản, sổ địa chỉ, thông báo và lịch sử chat CSKH |
| **Sản phẩm & Kho vận** | `categories`, `products`, `suppliers`, `inventory_receipts`, `inventory_receipt_details`, `reviews`, `gift_basket_templates` | Danh mục & thuế suất, sản phẩm/tồn kho, nhà cung cấp, phiếu nhập kho, đánh giá và mẫu giỏ quà |
| **Đơn hàng & Giao vận** | `cart_items`, `orders`, `order_details`, `payment_transactions`, `order_claims`, `shippers` | Giỏ hàng, đơn hàng, chi tiết đơn, giao dịch thanh toán, khiếu nại và thông tin tài xế Shipper |
| **Ưu đãi & Gamification** | `coupons`, `user_coupons`, `point_transactions`, `lucky_spin_prizes`*, `lucky_spin_history`* | Mã giảm giá, ví voucher, lịch sử điểm thưởng và cấu hình/lịch sử vòng quay may mắn |

*\*Các bảng từ migration `lucky_spin_migration.sql`.*

---

## 9. Cấu trúc thư mục dự án

```text
Fruitables-Web-App/
├── pom.xml                                  # Khai báo Maven dependencies & build WAR (Java 21)
└── src/
    └── main/
        ├── java/vn/edu/eaut/fruitables/
        │   ├── controller/
        │   │   ├── admin/                   # 24 Servlet phân hệ quản trị (/admin/*)
        │   │   ├── api/                     # 14 Servlet API JSON/AJAX (/api/*)
        │   │   ├── shipper/                 # ShipperPortalServlet (/shipper/*)
        │   │   └── web/                     # 26 Servlet phân hệ khách hàng & thanh toán
        │   ├── dao/
        │   │   ├── *.java                   # 18 Interface DAO (GenericDAO, IOrderDAO, IProductDAO...)
        │   │   └── impl/                    # 18 Triển khai JDBC kết hợp HikariCP (AbstractDAO...)
        │   ├── filter/
        │   │   ├── UTF8EncodingFilter.java
        │   │   ├── ActiveUserFilter.java
        │   │   ├── AuthorizationFilter.java
        │   │   ├── AdminAuthorizationFilter.java
        │   │   ├── ShipperAuthorizationFilter.java
        │   │   └── SessionTimeoutListener.java
        │   ├── mapper/                      # Chuyển đổi ResultSet thành Model Entity
        │   ├── model/
        │   │   ├── dto/                     # CartItemDTO, ReviewAnalysisDTO, LuckySpinResult...
        │   │   └── entity/                  # ProductModel, OrderModel, UserModel, ShipperModel...
        │   ├── service/
        │   │   ├── *.java                   # 10 Service Interfaces
        │   │   └── impl/                    # 11 Service Implementations (Email, Gemini, InventoryAgent...)
        │   └── util/                        # DBConnectionUtil, SecurityUtil, DistanceAndShippingUtil,
        │                                    # GeminiConfigUtil, AICircuitBreaker, ChatRateLimiter,
        │                                    # OnlineUserTracker, VnPayConfigUtil, MomoConfigUtil, FormatterUtil
        ├── resources/
        │   └── application.properties       # Cấu hình kết nối MySQL, HikariCP và SMTP Mail
        └── webapp/
            ├── WEB-INF/
            │   ├── web.xml                  # Welcome file (index.jsp) & session-timeout (300 phút)
            │   └── views/
            │       ├── admin/               # 21 trang JSP giao diện quản trị
            │       ├── components/          # Thành phần dùng chung (navbar, footer, admin-sidebar, svg-icons)
            │       ├── shipper/             # portal.jsp cho Shipper
            │       └── web/                 # 19 trang JSP giao diện khách hàng
            └── assets/                      # Tài nguyên tĩnh (CSS, JS, ảnh upload)
```

---

## 10. Hướng dẫn cài đặt & Khởi chạy

### 10.1. Yêu cầu môi trường
- **JDK:** 21
- **Maven:** 3.8+ (hoặc dùng Maven Wrapper trong `.mvn/`)
- **MySQL Server:** 8.0+
- **Servlet Container:** Apache Tomcat **9.x** *(bắt buộc Tomcat 9 do dùng namespace `javax.servlet`)*

### 10.2. Bước 1 — Clone mã nguồn
```bash
git clone https://github.com/NguyenThanh272805BA/JVPR.git
cd JVPR
```

### 10.3. Bước 2 — Khởi tạo cơ sở dữ liệu
1. Tạo database `fruitables_db`:
   ```sql
   CREATE DATABASE fruitables_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   ```
2. Import file dump SQL (`fruitables_db.sql`) và các script migration (nếu có sẵn ở máy cục bộ).

### 10.4. Bước 3 — Cấu hình ứng dụng
1. **Kết nối MySQL & SMTP Mail (`src/main/resources/application.properties`):**
   ```properties
   db.driver=com.mysql.cj.jdbc.Driver
   db.url=jdbc:mysql://localhost:3306/fruitables_db?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Ho_Chi_Minh
   db.username=your_mysql_username
   db.password=your_mysql_password

   hikari.minimumIdle=5
   hikari.maximumPoolSize=20
   hikari.idleTimeout=30000
   hikari.poolName=FruitablesHikariPool
   hikari.maxLifetime=1800000
   hikari.connectionTimeout=30000

   mail.sender.email=your_email@gmail.com
   mail.sender.password=your_gmail_app_password
   ```
2. **Cấu hình Google Gemini AI *(tùy chọn)*:**
   - Cách 1: Đặt biến môi trường `GEMINI_API_KEY` (1 key) hoặc `GEMINI_API_KEYS` (nhiều key phân cách bởi `,`).
   - Cách 2: Tạo file `src/main/resources/gemini.properties` *(đã có trong `.gitignore`)*:
     ```properties
     gemini.api.keys=key_1,key_2
     gemini.model=gemini-flash-lite-latest
     gemini.fallback.models=gemini-flash-lite-latest,gemini-3.5-flash-lite,gemini-3.1-flash-lite
     gemini.max.output.tokens=600
     gemini.temperature=0.4
     ```
3. **Cấu hình thanh toán *(tùy chọn)*:**
   - **VNPay Sandbox:** Kiểm tra `vnp_ReturnUrl`, `vnp_TmnCode`, `secretKey` trong `VnPayConfigUtil.java` (mặc định `http://localhost:8080/vnpay-return`).
   - **MoMo QR:** Cập nhật thông tin ví nhận trong `MomoConfigUtil.java`.

### 10.5. Bước 4 — Build & Deploy
- **Cách 1: Maven CLI + Apache Tomcat 9**
  ```bash
  mvn clean package
  ```
  Triển khai file `.war` trong `target/` vào `webapps/` của Tomcat 9 (đặt tên `ROOT.war` nếu chạy ở context path `/`).
- **Cách 2: IntelliJ IDEA + Smart Tomcat**
  1. Mở dự án Maven bằng IntelliJ IDEA.
  2. Cấu hình **Smart Tomcat** trỏ tới Apache Tomcat 9, **Context path:** `/`, **Port:** `8080`.
  3. Chạy ứng dụng và truy cập:
     - Trang khách hàng: `http://localhost:8080/home`
     - Trang quản trị: `http://localhost:8080/admin/dashboard`
     - Cổng Shipper: `http://localhost:8080/shipper/portal`

---

## 11. Lưu ý & Xử lý lỗi thường gặp

- **`ClassNotFoundException: javax.servlet...`:** Do chạy trên Tomcat 10/11 (`jakarta.servlet`). Cần chuyển về **Apache Tomcat 9.x**.
- **Lỗi font tiếng Việt:** Kiểm tra DB/bảng dùng `utf8mb4_unicode_ci`, giữ tham số `useUnicode=true&characterEncoding=UTF-8` trong JDBC URL và đảm bảo `UTF8EncodingFilter` hoạt động.
- **Không gửi được OTP qua Gmail:** Cần bật xác minh 2 bước và dùng **App Password** (16 ký tự), không dùng mật khẩu Gmail thông thường.
- **AI tạm ngưng phản hồi / quá tải:** Khi gặp 4 lỗi liên tiếp (`429`/timeout), `AICircuitBreaker` sẽ mở mạch 45 giây để bảo vệ Tomcat; nên khai báo nhiều key qua `GEMINI_API_KEYS` để hệ thống xoay vòng.
- **Tự động đăng xuất về `/login?message=AccountLocked`:** `ActiveUserFilter` kiểm tra cột `status` trong bảng `users`; tài khoản ở trạng thái `LOCKED`, `BANNED` hoặc `INACTIVE` sẽ bị vô hiệu hóa session ngay lập tức.

---

## 12. Hạn chế hiện tại & Hướng phát triển

### 12.1. Hạn chế
1. **Sai số khoảng cách vận chuyển Haversine:** Với đơn ngoài 30 quận/huyện Hà Nội, khoảng cách được ước lượng qua đường chim bay nhân hệ số đường bộ nên có thể lệch khoảng `8–15%` so với lộ trình thực tế.
2. **Phụ thuộc dịch vụ AI bên ngoài:** Dù có LRU Cache và Circuit Breaker, các truy vấn hoàn toàn mới hoặc ảnh chụp chất lượng thấp/thiếu sáng vẫn phụ thuộc vào trạng thái mạng và hạn mức của Google Gemini API.
3. **Bộ nhớ đệm cục bộ (In-memory):** `RESPONSE_CACHE` và `ChatRateLimiter` hiện lưu trực tiếp trên tiến trình của một nút Tomcat; chưa đồng bộ nếu triển khai nhiều node cân bằng tải song song.
4. **Cổng MoMo:** Hiện dừng ở luồng sinh mã QR chuyển khoản P2P / mô phỏng xác nhận, chưa kết nối API doanh nghiệp chính thức như VNPay Sandbox.

### 12.2. Hướng phát triển
- Tích hợp API bản đồ định tuyến thực tế (ví dụ Google Maps / Goong / OpenRouteService) để thay thế ước lượng Haversine.
- Di chuyển LRU Cache và Rate Limiter sang **Redis** nhằm hỗ trợ triển khai đa máy chủ chịu tải cao.
- Huấn luyện / tinh chỉnh mô hình thị giác máy tính chuyên biệt để phân loại độ chín và sâu bệnh cho nông sản Việt Nam chính xác hơn.
- Xây dựng ứng dụng di động riêng cho đội ngũ Shipper hỗ trợ định vị hành trình giao hàng thời gian thực.
