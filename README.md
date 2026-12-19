# Fruitables Web App

Ứng dụng web thương mại điện tử kinh doanh trái cây và thực phẩm sạch, xây dựng theo kiến trúc MVC trên nền tảng **Java Servlet / JSP**, hỗ trợ đầy đủ luồng mua sắm cho khách hàng, cổng giao hàng cho Shipper và trang quản trị tích hợp báo cáo & trợ lý AI.

---

## Công nghệ sử dụng

- **Ngôn ngữ & Nền tảng:** Java 21, Maven (`war`), Apache Tomcat 9 (Servlet API 4.0.1, JSP 2.3.3, JSTL 1.2)
- **Cơ sở dữ liệu & Kết nối:** MySQL 8.x (`mysql-connector-java` 8.0.33), HikariCP 5.0.1
- **Thư viện & Tích hợp:**
  - **Gson 2.10.1:** Xử lý JSON cho các endpoint API
  - **iTextPDF 5.5.13.3:** Xuất hóa đơn PDF
  - **Apache POI 5.2.5 (`poi`, `poi-ooxml`):** Xuất báo cáo Excel
  - **JavaMail 1.6.2:** Gửi email OTP và thông báo hệ thống
  - **Google Gemini API:** Chatbot AI hỗ trợ khách hàng và trợ lý AI phân tích tồn kho / quản trị
  - **Cổng thanh toán:** VNPay Sandbox, MoMo, Thanh toán khi nhận hàng (COD)

---

## Tính năng chính

### 1. Khách hàng (`web`)
- Xem trang chủ (`/home`, `/trang-chu`), cửa hàng, tìm kiếm/lọc sản phẩm, xem chi tiết & đánh giá sản phẩm
- Đăng ký, đăng nhập, xác thực OTP qua email, quên/đặt lại mật khẩu, quản lý hồ sơ và sổ địa chỉ
- Giỏ hàng, tính phí vận chuyển theo khoảng cách, áp dụng mã giảm giá
- Đặt hàng & thanh toán qua **COD**, **VNPay**, **MoMo**; theo dõi lịch sử đơn hàng và tra cứu đơn cho khách vãng lai
- Hủy đơn, gửi khiếu nại đơn hàng, đặt giỏ quà trái cây, tham gia vòng quay may mắn
- Chatbot AI tư vấn và chat trực tuyến với bộ phận CSKH

### 2. Quản trị viên (`admin`)
- Dashboard (`/admin/dashboard`) thống kê doanh thu, chi phí, lợi nhuận gộp, KPI và biểu đồ trực quan
- Quản lý sản phẩm, danh mục, kho hàng, mã giảm giá, đơn hàng, khiếu nại và lịch sử giao thất bại
- Điều phối giao hàng cho Shipper và đối soát COD
- Quản lý người dùng, nhân viên và phân quyền theo vai trò (RBAC), theo dõi trạng thái trực tuyến
- Trợ lý AI quản trị & phân tích tồn kho; xuất hóa đơn PDF và báo cáo Excel

### 3. Shipper (`shipper`)
- Cổng giao hàng (`/shipper/portal`, `/shipper/my-orders`) xem đơn được phân công, cập nhật trạng thái giao hàng và đối soát COD

---

## Cấu trúc thư mục

```text
Fruitables-Web-App/
├── pom.xml
└── src/
    └── main/
        ├── java/vn/edu/eaut/fruitables/
        │   ├── controller/
        │   │   ├── admin/       # Servlet quản trị (Dashboard, Sản phẩm, Đơn hàng, Kho, Điều phối...)
        │   │   ├── api/         # API JSON/AJAX (Giỏ hàng, Ship, AI Chat, Biểu đồ, Trạng thái online...)
        │   │   ├── shipper/     # Cổng giao hàng cho Shipper
        │   │   └── web/         # Servlet phía khách hàng & xử lý thanh toán
        │   ├── dao/             # Tầng truy xuất dữ liệu (JDBC / HikariCP)
        │   ├── filter/          # Bộ lọc UTF-8, phân quyền RBAC và theo dõi session
        │   ├── mapper/          # Ánh xạ dữ liệu từ ResultSet sang Entity
        │   ├── model/           # Entity và DTO
        │   ├── service/         # Tầng xử lý nghiệp vụ và tích hợp Gemini AI
        │   └── util/            # Tiện ích DB, bảo mật, phí ship, VNPay, MoMo, GeminiConfig...
        ├── resources/
        │   └── application.properties
        └── webapp/
            └── WEB-INF/
                ├── web.xml
                └── views/       # Giao diện JSP (web, admin, shipper, components)
```

---

## Hướng dẫn cài đặt & chạy dự án

### 1. Yêu cầu môi trường
- **JDK:** 21
- **Maven:** 3.x
- **Cơ sở dữ liệu:** MySQL 8.x
- **Web Server:** Apache Tomcat 9.x (hỗ trợ `javax.servlet` 4.0)

### 2. Clone mã nguồn
```bash
git clone https://github.com/NguyenThanh272805BA/JVPR.git
cd JVPR
```

### 3. Thiết lập cơ sở dữ liệu
Tạo database `fruitables_db` trên MySQL (charset `utf8mb4_unicode_ci`) và import script SQL của dự án (nếu có sẵn file dump ở máy cục bộ).

### 4. Cấu hình ứng dụng
1. Mở file `src/main/resources/application.properties` và cập nhật thông tin kết nối MySQL & email gửi OTP:
   ```properties
   db.driver=com.mysql.cj.jdbc.Driver
   db.url=jdbc:mysql://localhost:3306/fruitables_db?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Ho_Chi_Minh
   db.username=your_mysql_username
   db.password=your_mysql_password

   mail.sender.email=your_email@gmail.com
   mail.sender.password=your_app_password
   ```
2. *(Tùy chọn - tính năng AI)* Thiết lập biến môi trường `GEMINI_API_KEY` (hoặc `GEMINI_API_KEYS`) hoặc tạo file `src/main/resources/gemini.properties` (file này đã được thêm vào `.gitignore`):
   ```properties
   gemini.api.key=your_gemini_api_key
   ```
3. *(Tùy chọn - thanh toán)* Kiểm tra URL callback trong `VnPayConfigUtil.java` (`http://localhost:8080/vnpay-return`) và `MomoConfigUtil.java` cho phù hợp với cổng chạy Tomcat của bạn.

### 5. Build và chạy
- **Cách 1 (Maven CLI):**
  ```bash
  mvn clean package
  ```
  Triển khai file `.war` tạo ra trong thư mục `target/` lên Apache Tomcat 9 (nên đặt Application Context là `/`).
- **Cách 2 (IntelliJ IDEA + Smart Tomcat):**
  Mở dự án bằng IntelliJ IDEA, cấu hình Tomcat Server với Context Path `/` và cổng `8080`, sau đó chạy ứng dụng.

Truy cập trang chủ tại: `http://localhost:8080/home`
