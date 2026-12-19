# Fruitables Web App

Hệ thống thương mại điện tử kinh doanh trái cây và thực phẩm sạch (**Fruitables**), phát triển theo kiến trúc **Java Web MVC (Servlet / JSP)** với Maven, MySQL và HikariCP. Dự án hỗ trợ đầy đủ 3 phân hệ người dùng (**Khách hàng**, **Quản trị viên / Nhân viên bán hàng**, **Shipper**), tích hợp thanh toán trực tuyến (**VNPay**, **MoMo**, **COD**), tính phí vận chuyển theo khoảng cách địa lý, xuất hóa đơn **PDF / báo cáo Excel**, và **trợ lý AI (Google Gemini)** có cơ chế Circuit Breaker & xoay vòng API Key.

---

## Mục lục

- [1. Công nghệ & Thư viện sử dụng](#1-công-nghệ--thư-viện-sử-dụng)
- [2. Kiến trúc hệ thống & Cơ chế nổi bật](#2-kiến-trúc-hệ-thống--cơ-chế-nổi-bật)
- [3. Phân quyền hệ thống (RBAC)](#3-phân-quyền-hệ-thống-rbac)
- [4. Chi tiết tính năng & Endpoints](#4-chi-tiết-tính-năng--endpoints)
- [5. Thiết kế cơ sở dữ liệu (MySQL)](#5-thiết-kế-cơ-sở-dữ-liệu-mysql)
- [6. Cấu trúc thư mục dự án](#6-cấu-trúc-thư-mục-dự-án)
- [7. Hướng dẫn cài đặt & Khởi chạy](#7-hướng-dẫn-cài-đặt--khởi-chạy)
- [8. Lưu ý & Xử lý lỗi thường gặp](#8-lưu-ý--xử-lý-lỗi-thường-gặp)

---

## 1. Công nghệ & Thư viện sử dụng

| Thành phần | Công nghệ / Phiên bản | Vai trò |
|---|---|---|
| **Ngôn ngữ & Build** | Java 21, Maven (`war`) | Biên dịch và đóng gói ứng dụng Web |
| **Web Container** | Apache Tomcat 9.x | Chạy Servlet 4.0.1 / JSP 2.3.3 (`javax.servlet`) |
| **Giao diện (View)** | JSP, JSTL 1.2, HTML5, CSS3, JavaScript, AJAX | Render giao diện phía server và tương tác động |
| **Cơ sở dữ liệu** | MySQL 8.x (`mysql-connector-java` 8.0.33) | Lưu trữ dữ liệu nghiệp vụ (`utf8mb4_unicode_ci`) |
| **Connection Pool** | HikariCP 5.0.1 | Quản lý pool kết nối DB hiệu năng cao |
| **JSON** | Gson 2.10.1 | Parse/Serialize JSON cho các API nội bộ & Gemini AI |
| **Xuất PDF** | iTextPDF 5.5.13.3 | Tạo và tải xuống hóa đơn đơn hàng dạng PDF |
| **Xuất Excel** | Apache POI 5.2.5 (`poi`, `poi-ooxml`) | Xuất báo cáo thống kê Dashboard ra file `.xlsx` |
| **Gửi Email** | JavaMail (`javax.mail`) 1.6.2 | Gửi mã OTP đăng ký / đặt lại mật khẩu và thông báo |
| **AI Assistant** | Google Gemini API | Chatbot tư vấn khách hàng, hỗ trợ nội dung sản phẩm & phân tích tồn kho |
| **Thanh toán** | VNPay Sandbox (`HmacSHA512`), MoMo QR P2P, COD | Xử lý thanh toán trực tuyến và đối soát IPN |

---

## 2. Kiến trúc hệ thống & Cơ chế nổi bật

### 2.1. Mô hình MVC phân tầng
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

### 2.2. Các cơ chế kỹ thuật tích hợp sẵn
- **Connection Pooling (`DBConnectionUtil`):** Sử dụng HikariCP với `cachePrepStmts=true`, `prepStmtCacheSize=250`, cấu hình từ `application.properties`.
- **Giám sát phiên & Khóa tài khoản tức thì (`ActiveUserFilter`, `OnlineUserTracker`, `SessionTimeoutListener`):** Theo dõi người dùng đang online thời gian thực; tự động đồng bộ trạng thái người dùng từ DB (mỗi 15 giây hoặc ngay lập tức ở đường dẫn `/admin/*`, `/shipper/*`) để vô hiệu hóa session ngay khi tài khoản bị chuyển sang `LOCKED`, `BANNED` hoặc `INACTIVE`.
- **AI Resilience (`GeminiConfigUtil`, `AICircuitBreaker`, `ChatRateLimiter`):**
  - Hỗ trợ nạp nhiều Gemini API Key (`GEMINI_API_KEYS` / `gemini.properties`) để xoay vòng và tự động đưa key chạm ngưỡng HTTP `429` vào cooldown 60 giây.
  - Hỗ trợ danh sách fallback model (mặc định bắt đầu từ `gemini-flash-lite-latest`).
  - **Circuit Breaker** (`CLOSED` → `OPEN` sau 4 lỗi liên tiếp với thời gian ngắt mạch 45 giây → `HALF_OPEN`) giúp tránh nghẽn thread pool của Tomcat khi API bên ngoài quá tải.
  - **Rate Limiter** kiểm soát tần suất gửi tin nhắn của người dùng tới chatbot.
- **Tính phí vận chuyển theo khoảng cách địa lý (`DistanceAndShippingUtil`):** Tính cự ly xuất phát từ kho hàng tại *Đường Trịnh Văn Bô, Nam Từ Liêm, Hà Nội*, hỗ trợ bảng cự ly 30 quận/huyện Hà Nội và tọa độ GPS 63 tỉnh/thành cùng các khu vực đặc biệt.
- **Bảo mật:** Mật khẩu băm bằng `SHA-256` (`SecurityUtil`); xác thực giao dịch VNPay bằng chữ ký `HmacSHA512` trên cả Return URL và IPN.

---

## 3. Phân quyền hệ thống (RBAC)

Hệ thống phân quyền dựa trên bảng `roles` và được kiểm soát bởi các WebFilter:

| `role_id` | Mã vai trò | Mô tả | Phạm vi truy cập |
|---|---|---|---|
| `1` | `SUPER_ADMIN` | Quản trị viên cấp cao nhất | Toàn quyền khu vực khách hàng, `/admin/*` và `/shipper/*` |
| `2` | `SALE` | Nhân viên bán hàng / Duyệt đơn | Khu vực khách hàng và trang quản trị `/admin/*` |
| `3` | `USER` | Khách hàng đã đăng ký | Mua sắm, giỏ hàng, thanh toán, lịch sử đơn, vòng quay, hồ sơ |
| `4` | `SHIPPER` | Nhân viên giao hàng | Cổng giao hàng `/shipper/*` và các chức năng giao vận |
| *Guest* | Khách vãng lai | Chưa đăng nhập | Xem sản phẩm, giỏ hàng, đặt hàng (`/checkout`), tra cứu đơn (`/guest-tracking`) |

---

## 4. Chi tiết tính năng & Endpoints

### 4.1. Phân hệ Khách hàng (`controller.web`)

| Nhóm chức năng | URL Endpoint | Servlet | Mô tả |
|---|---|---|---|
| **Trang chủ & Cửa hàng** | `/home`, `/trang-chu`, `/shop`, `/product-detail` | `HomeServlet`, `ShopServlet`, `ProductDetailServlet` | Hiển thị sản phẩm nổi bật, lọc theo danh mục/tìm kiếm, chi tiết sản phẩm, nguồn gốc xuất xứ & đánh giá |
| **Xác thực & Tài khoản** | `/login`, `/register`, `/verify-otp`, `/logout`, `/forgot-password`, `/reset-password`, `/profile` | `LoginServlet`, `RegisterServlet`, `VerifyOtpServlet`, `LogoutServlet`, `ForgotPasswordServlet`, `ResetPasswordServlet`, `ProfileServlet` | Đăng nhập, đăng ký, xác thực OTP qua email, khôi phục mật khẩu, cập nhật thông tin cá nhân & sổ địa chỉ |
| **Giỏ hàng & Khuyến mãi** | `/cart`, `/apply-coupon`, `/promotions`, `/gift-basket-builder`, `/lucky-spin` | `CartServlet`, `ApplyCouponServlet`, `PromotionServlet`, `GiftBasketServlet`, `LuckySpinServlet` | Quản lý giỏ hàng, áp dụng mã giảm giá, trang khuyến mãi, tự chọn giỏ quà trái cây, vòng quay may mắn nhận thưởng |
| **Đặt hàng & Thanh toán** | `/checkout`, `/create-vnpay-payment`, `/vnpay-return`, `/vnpay-ipn`, `/mock-payment`, `/momo-payment`, `/momo-return` | `CheckoutServlet`, `CreateVnPayPaymentServlet`, `VnPayReturnServlet`, `RealVnPayIPNServlet`, `MockVnPayServlet`, `MomoPaymentServlet`, `MomoReturnServlet` | Đặt hàng cho cả thành viên & khách vãng lai; hỗ trợ COD, VNPay Sandbox, Mock VNPay, MoMo QR |
| **Hậu mãi & Khiếu nại** | `/order-history`, `/guest-tracking`, `/order/cancel`, `/order/claim`, `/submit-review` | `OrderHistoryServlet`, `GuestOrderTrackingServlet`, `CancelOrderServlet`, `OrderClaimServlet`, `ReviewServlet` | Theo dõi trạng thái đơn, tra cứu đơn theo mã cho khách vãng lai, hủy đơn có lý do, gửi khiếu nại và đánh giá sản phẩm |

### 4.2. Phân hệ Quản trị (`controller.admin`)

| Nhóm chức năng | URL Endpoint | Servlet | Mô tả |
|---|---|---|---|
| **Dashboard & Báo cáo** | `/admin/dashboard`, `/admin/dashboard/export-excel` | `AdminDashboardServlet`, `AdminExportExcelServlet` | Tổng quan doanh thu, chi phí, lợi nhuận gộp, KPI so sánh, xuất báo cáo Excel |
| **Sản phẩm & Danh mục** | `/admin/products`, `/admin/products/add`, `/admin/products/edit`, `/admin/products/delete`, `/admin/products/toggle-status`, `/admin/categories`, `/admin/categories/add`, `/admin/categories/edit` | `ProductManageServlet`, `ProductUploadServlet`, `ProductEditServlet`, `CategoryManageServlet` | CRUD sản phẩm, upload ảnh, bật/tắt trạng thái kinh doanh, quản lý danh mục & thuế suất |
| **Kho hàng & Nhà cung cấp** | `/admin/inventory`, `/admin/inventory/create`, `/admin/inventory/detail`, `/admin/inventory/quick-product`, `/admin/suppliers` | `InventoryManageServlet` | Quản lý phiếu nhập kho, chi tiết lô nhập, thêm nhanh sản phẩm khi nhập và danh sách nhà cung cấp |
| **AI Quản trị & Xả hàng** | `/admin/inventory-agent`, `/api/inventory-agent` | `AdminInventoryAgentServlet` | Trợ lý AI phân tích dữ liệu tồn kho thực tế từ DB và đề xuất phương án xả hàng / nhập hàng |
| **Đơn hàng & Điều phối** | `/admin/orders`, `/admin/orders/dispatch`, `/admin/orders/export-invoice`, `/admin/delivery-failures`, `/admin/claims` | `OrderManageServlet`, `AdminDispatchServlet`, `ExportInvoiceServlet`, `AdminDeliveryFailuresServlet`, `AdminClaimManageServlet` | Duyệt/cập nhật đơn hàng, phân công shipper giao hàng, xuất hóa đơn PDF, xử lý đơn giao thất bại & khiếu nại |
| **Khuyến mãi & Tương tác** | `/admin/coupons`, `/admin/coupons/add`, `/admin/coupons/edit`, `/admin/coupons/toggle-status`, `/admin/coupons/hard-delete`, `/admin/lucky-spin`, `/admin/reviews`, `/admin/chat` | `CouponManageServlet`, `CouponEditServlet`, `CouponActionServlet`, `AdminLuckySpinServlet`, `AdminReviewManageServlet`, `AdminChatServlet` | Quản lý voucher, cấu hình phần thưởng vòng quay may mắn, kiểm duyệt đánh giá và chat CSKH trực tuyến |
| **Người dùng & Hệ thống** | `/admin/users`, `/admin/users/stats`, `/admin/users/detail`, `/admin/customers`, `/admin/employees`, `/admin/device-preview` | `UserManageServlet`, `AdminCustomerServlet`, `AdminEmployeeServlet`, `AdminDevicePreviewServlet` | Quản lý khách hàng, nhân viên, phân quyền RBAC, xem chi tiết thống kê người dùng và xem trước giao diện thiết bị |

### 4.3. Phân hệ Shipper (`controller.shipper`)

| URL Endpoint | Servlet | Mô tả |
|---|---|---|
| `/shipper/portal`, `/shipper/my-orders` | `ShipperPortalServlet` | Danh sách đơn hàng được phân công giao, cập nhật trạng thái giao thành công/thất bại và đối soát tiền thu hộ COD |
| `/shipper/failures` | `AdminDeliveryFailuresServlet` | Theo dõi và xử lý các đơn hàng giao không thành công |

### 4.4. API nội bộ (`controller.api`)

| URL Endpoint | Servlet | Chức năng |
|---|---|---|
| `/api/add-to-cart` | `AddToCartAPIServlet` | Thêm sản phẩm vào giỏ hàng qua AJAX |
| `/api/search-products` | `SearchProductAPIServlet` | Tìm kiếm sản phẩm tức thì (live search) |
| `/api/calculate-shipping` | `CalculateShippingAPIServlet` | Tính phí vận chuyển dựa trên địa chỉ giao hàng |
| `/api/coupon` | `CouponAPIServlet` | Kiểm tra và áp dụng mã giảm giá theo thời gian thực |
| `/api/user-addresses` | `UserAddressAPIServlet` | CRUD địa chỉ giao hàng của người dùng |
| `/api/lucky-spin` | `LuckySpinAPIServlet` | Thực hiện quay thưởng và lưu kết quả vào ví voucher/điểm |
| `/api/ai-chat` | `AIChatAPIServlet` | Chatbot AI hỗ trợ khách hàng |
| `/api/admin/ai-assistant`, `/api/admin/product-ai` | `AdminAIChatAPIServlet`, `AdminProductAIApiServlet` | Trợ lý AI cho Admin & hỗ trợ sinh/gợi ý thông tin sản phẩm |
| `/api/chat` | `ChatAPIServlet` | Nhắn tin trực tuyến giữa khách hàng và Admin/CSKH |
| `/api/notifications` | `NotificationAPIServlet` | Lấy và đánh dấu đã đọc thông báo hệ thống |
| `/api/link-email` | `LinkEmailAPIServlet` | Liên kết / cập nhật email tài khoản |
| `/api/presence/ping`, `/api/presence/status` | `PresenceAPIServlet` | Heartbeat duy trì và kiểm tra trạng thái online của người dùng |
| `/api/dashboard-overview`, `/api/chart-data`, `/api/order-status-data`, `/api/category-distribution`, `/api/category-products`, `/api/payment-distribution`, `/api/top-products`, `/api/order-trends`, `/api/shipper-performance`, `/api/delivery-slots`, `/api/shipper-failure-stats`, `/api/customer-engagement` | `ChartDataAPIServlet` | Cung cấp dữ liệu JSON cho toàn bộ biểu đồ thống kê trên Admin Dashboard |

---

## 5. Thiết kế cơ sở dữ liệu (MySQL)

Cơ sở dữ liệu mặc định mang tên `fruitables_db` gồm **21 bảng** chính:

| Nhóm dữ liệu | Tên bảng | Mô tả |
|---|---|---|
| **Tài khoản & Phân quyền** | `roles`, `users`, `user_addresses`, `notifications`, `chat_messages` | Lưu vai trò RBAC, thông tin tài khoản, sổ địa chỉ, thông báo và lịch sử chat CSKH |
| **Sản phẩm & Kho vận** | `categories`, `products`, `suppliers`, `inventory_receipts`, `inventory_receipt_details`, `reviews`, `gift_basket_templates` | Danh mục kèm thuế suất, sản phẩm & tồn kho, nhà cung cấp, phiếu nhập kho, đánh giá và mẫu giỏ quà |
| **Đơn hàng & Giao vận** | `cart_items`, `orders`, `order_details`, `payment_transactions`, `order_claims`, `shippers` | Giỏ hàng, đơn hàng, chi tiết đơn, lịch sử giao dịch thanh toán, khiếu nại và thông tin tài xế Shipper |
| **Ưu đãi & Điểm thưởng** | `coupons`, `user_coupons`, `point_transactions` | Mã giảm giá, ví voucher của người dùng và lịch sử tích/đổi điểm |

---

## 6. Cấu trúc thư mục dự án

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
        │   │   └── impl/                    # 11 Service Implementations (bao gồm EmailServiceImpl, GeminiServiceImpl)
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

## 7. Hướng dẫn cài đặt & Khởi chạy

### 7.1. Yêu cầu môi trường
- **JDK:** 21
- **Maven:** 3.8+ (hoặc sử dụng Maven Wrapper đi kèm trong `.mvn/`)
- **MySQL Server:** 8.0+
- **Servlet Container:** Apache Tomcat **9.x** *(lưu ý dùng Tomcat 9 vì dự án sử dụng namespace `javax.servlet`)*

### 7.2. Bước 1 — Clone mã nguồn
```bash
git clone https://github.com/NguyenThanh272805BA/JVPR.git
cd JVPR
```

### 7.3. Bước 2 — Khởi tạo cơ sở dữ liệu
1. Khởi chạy MySQL và tạo database `fruitables_db`:
   ```sql
   CREATE DATABASE fruitables_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   ```
2. Import file SQL dump / migration của dự án vào `fruitables_db` (nếu có sẵn bản dump cục bộ như `fruitables_db.sql`).

### 7.4. Bước 3 — Cấu hình ứng dụng
1. **Kết nối DB & Email (`src/main/resources/application.properties`):**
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
   - Cách 1: Đặt biến môi trường hệ thống `GEMINI_API_KEY` (1 key) hoặc `GEMINI_API_KEYS` (nhiều key cách nhau bởi dấu phẩy `,`).
   - Cách 2: Tạo file `src/main/resources/gemini.properties` *(đã được `.gitignore` loại trừ khỏi git)*:
     ```properties
     gemini.api.keys=key_1,key_2
     gemini.model=gemini-flash-lite-latest
     gemini.fallback.models=gemini-flash-lite-latest,gemini-3.5-flash-lite,gemini-3.1-flash-lite
     gemini.max.output.tokens=600
     gemini.temperature=0.4
     ```
3. **Cấu hình thanh toán *(tùy chọn)*:**
   - **VNPay Sandbox:** Kiểm tra `vnp_ReturnUrl`, `vnp_TmnCode`, `secretKey` trong `VnPayConfigUtil.java` (mặc định trỏ về `http://localhost:8080/vnpay-return`).
   - **MoMo QR:** Chỉnh thông tin ví nhận trong `MomoConfigUtil.java`.

### 7.5. Bước 4 — Build & Deploy
- **Cách 1: Dùng Maven CLI + Apache Tomcat 9**
  ```bash
  mvn clean package
  ```
  Copy file `.war` sinh ra trong `target/` vào thư mục `webapps/` của Tomcat 9 (đổi tên thành `ROOT.war` nếu muốn chạy ở context path `/`), sau đó khởi động Tomcat.
- **Cách 2: Dùng IntelliJ IDEA + Smart Tomcat**
  1. Mở dự án Maven trong IntelliJ IDEA.
  2. Tạo cấu hình **Smart Tomcat** trỏ tới Apache Tomcat 9.
  3. Đặt **Context path** là `/` và cổng `8080` (để khớp với `vnp_ReturnUrl` và các đường dẫn điều hướng).
  4. Nhấn **Run** và truy cập:
     - Trang khách hàng: `http://localhost:8080/home`
     - Trang quản trị: `http://localhost:8080/admin/dashboard`
     - Cổng Shipper: `http://localhost:8080/shipper/portal`

---

## 8. Lưu ý & Xử lý lỗi thường gặp

- **Lỗi `ClassNotFoundException: javax.servlet...` khi chạy:** Do chạy nhầm trên Apache Tomcat 10/11 (sử dụng `jakarta.servlet`). Cần chuyển về **Apache Tomcat 9.x**.
- **Lỗi font tiếng Việt khi lưu/hiển thị:** Đảm bảo database và các bảng dùng `utf8mb4_unicode_ci`, chuỗi JDBC giữ tham số `useUnicode=true&characterEncoding=UTF-8`, và không tắt `UTF8EncodingFilter`.
- **Lỗi không gửi được OTP qua email:** Gmail yêu cầu dùng **App Password** (Mật khẩu ứng dụng 16 ký tự sau khi bật xác minh 2 bước), không dùng mật khẩu đăng nhập Gmail thông thường.
- **Lỗi AI báo quá tải hoặc tạm ngưng phản hồi:** Nếu gặp liên tiếp lỗi `429 Too Many Requests`, `AICircuitBreaker` sẽ tự ngắt mạch 45 giây để bảo vệ Tomcat; nên cung cấp nhiều key qua `GEMINI_API_KEYS` để hệ thống tự xoay vòng.
- **Bị tự động đẩy về `/login?message=AccountLocked`:** `ActiveUserFilter` kiểm tra cột `status` trong bảng `users`; tài khoản có trạng thái `LOCKED`, `BANNED` hoặc `INACTIVE` sẽ bị hủy session ngay lập tức.
