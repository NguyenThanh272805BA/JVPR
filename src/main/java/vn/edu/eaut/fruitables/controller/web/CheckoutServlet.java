package vn.edu.eaut.fruitables.controller.web;

import vn.edu.eaut.fruitables.dao.impl.ProductDAOImpl;
import vn.edu.eaut.fruitables.model.dto.CartItemDTO;
import vn.edu.eaut.fruitables.model.entity.OrderModel;
import vn.edu.eaut.fruitables.model.entity.ProductModel;
import vn.edu.eaut.fruitables.model.entity.UserModel;
import vn.edu.eaut.fruitables.service.IOrderService;
import vn.edu.eaut.fruitables.service.impl.OrderServiceImpl;
import vn.edu.eaut.fruitables.util.DistanceAndShippingUtil;
import vn.edu.eaut.fruitables.util.DistanceAndShippingUtil.ShippingCalculationResult;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@WebServlet(urlPatterns = {"/checkout"})
public class CheckoutServlet extends HttpServlet {

    private IOrderService orderService;

    public CheckoutServlet() {
        this.orderService = new OrderServiceImpl();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        HttpSession session = request.getSession();

        @SuppressWarnings("unchecked")
        Map<Long, CartItemDTO> cart = (Map<Long, CartItemDTO>) session.getAttribute("CART");

        // Nếu giỏ hàng trống, đá về trang cửa hàng
        if (cart == null || cart.isEmpty()) {
            response.sendRedirect(request.getContextPath() + "/shop");
            return;
        }

        // Lấy danh sách địa chỉ đã lưu & cập nhật điểm thành viên nếu khách đã đăng nhập
        UserModel user = (UserModel) session.getAttribute("USERMODEL");
        if (user != null) {
            vn.edu.eaut.fruitables.dao.IUserDAO userDAO = new vn.edu.eaut.fruitables.dao.impl.UserDAOImpl();
            UserModel freshUser = userDAO.findById(user.getId());
            if (freshUser != null) {
                session.setAttribute("USERMODEL", freshUser);
                user = freshUser;
            }
            vn.edu.eaut.fruitables.dao.IUserAddressDAO userAddressDAO = new vn.edu.eaut.fruitables.dao.impl.UserAddressDAOImpl();
            List<vn.edu.eaut.fruitables.model.entity.UserAddressModel> addrs = userAddressDAO.findByUserId(user.getId());
            if (addrs == null || addrs.isEmpty()) {
                // Tự động đồng bộ từ lịch sử các đơn hàng trước đây nếu sổ địa chỉ còn trống
                try {
                    vn.edu.eaut.fruitables.dao.IOrderDAO orderDAO = new vn.edu.eaut.fruitables.dao.impl.OrderDAOImpl();
                    List<vn.edu.eaut.fruitables.model.entity.OrderModel> pastOrders = orderDAO.findByUserId(user.getId());
                    if (pastOrders != null && !pastOrders.isEmpty()) {
                        java.util.Set<String> seenAddrs = new java.util.HashSet<>();
                        for (vn.edu.eaut.fruitables.model.entity.OrderModel pastOrder : pastOrders) {
                            String shipAddr = pastOrder.getShippingAddress();
                            if (shipAddr != null && !shipAddr.trim().isEmpty() && seenAddrs.add(shipAddr.trim().toLowerCase())) {
                                vn.edu.eaut.fruitables.model.entity.UserAddressModel autoAddr = new vn.edu.eaut.fruitables.model.entity.UserAddressModel();
                                autoAddr.setUserId(user.getId());
                                autoAddr.setRecipientName(pastOrder.getRecipientName() != null ? pastOrder.getRecipientName() : user.getFullName());
                                autoAddr.setPhone(pastOrder.getPhone() != null ? pastOrder.getPhone() : user.getPhone());
                                autoAddr.setFullAddress(shipAddr.trim());
                                autoAddr.setStreetAddress(shipAddr.trim());
                                autoAddr.setIsDefault(addrs == null || addrs.isEmpty());
                                userAddressDAO.save(autoAddr);
                            }
                        }
                        addrs = userAddressDAO.findByUserId(user.getId());
                    }
                } catch (Exception ignored) {}
            }
            request.setAttribute("savedAddresses", addrs);
        }

        // Nếu hợp lệ, hiển thị trang checkout
        request.getRequestDispatcher("/WEB-INF/views/web/checkout.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession();

        // 1. Lấy thông tin khách hàng hiện tại
        UserModel user = (UserModel) session.getAttribute("USERMODEL");
        Long userId = (user != null) ? user.getId() : null;

        // Kiểm tra giỏ hàng sớm trước khi xử lý đặt hàng
        @SuppressWarnings("unchecked")
        Map<Long, CartItemDTO> cart = (Map<Long, CartItemDTO>) session.getAttribute("CART");
        if (cart == null || cart.isEmpty()) {
            response.sendRedirect(request.getContextPath() + "/cart");
            return;
        }

        // 2. Lấy thông tin từ form checkout
        String fullName = request.getParameter("fullName");
        String email = request.getParameter("email");
        String phone = request.getParameter("phone");
        String address = request.getParameter("address");
        String provinceName = request.getParameter("provinceName");
        String districtName = request.getParameter("districtName");
        String wardName = request.getParameter("wardName");
        String streetParam = request.getParameter("street");
        String savedAddressIdStr = request.getParameter("savedAddressId");
        String notes = request.getParameter("notes");
        String paymentMethod = request.getParameter("paymentMethod"); // COD, VNPAY, MOMO

        if ((fullName == null || fullName.trim().isEmpty()) && user != null) {
            fullName = user.getFullName();
        }
        if ((email == null || email.trim().isEmpty()) && user != null) {
            email = user.getEmail();
        }

        Double addrLat = null;
        Double addrLng = null;
        boolean usedSavedAddress = false;
        if (user != null && savedAddressIdStr != null && !savedAddressIdStr.trim().isEmpty()) {
            try {
                Long savedAddrId = Long.parseLong(savedAddressIdStr.trim());
                vn.edu.eaut.fruitables.dao.IUserAddressDAO uaDAO = new vn.edu.eaut.fruitables.dao.impl.UserAddressDAOImpl();
                vn.edu.eaut.fruitables.model.entity.UserAddressModel savedAddr = uaDAO.findById(savedAddrId);
                if (savedAddr != null && savedAddr.getUserId().equals(user.getId())) {
                    usedSavedAddress = true;
                    provinceName = savedAddr.getProvince();
                    districtName = savedAddr.getDistrict();
                    wardName = savedAddr.getWard();
                    streetParam = (savedAddr.getStreetAddress() != null && !savedAddr.getStreetAddress().trim().isEmpty())
                            ? savedAddr.getStreetAddress() : savedAddr.getFullAddress();
                    if (address == null || address.trim().isEmpty()) {
                        address = savedAddr.getFullAddress();
                    }
                    addrLat = savedAddr.getLatitude();
                    addrLng = savedAddr.getLongitude();
                }
            } catch (Exception ignored) {}
        }

        // BẮT BUỘC KIỂM TRA TÊN, SĐT & ĐỊA CHỈ GIAO HÀNG HỢP LỆ
        if (fullName == null || fullName.trim().length() < 2) {
            session.setAttribute("checkoutError", "Vui lòng nhập họ và tên người nhận hàng!");
            response.sendRedirect(request.getContextPath() + "/checkout");
            return;
        }
        String phoneDigits = phone != null ? phone.replaceAll("[^0-9]", "") : "";
        if (phoneDigits.length() < 9 || phoneDigits.length() > 12) {
            session.setAttribute("checkoutError", "Vui lòng nhập số điện thoại liên hệ hợp lệ (9 - 12 chữ số)!");
            response.sendRedirect(request.getContextPath() + "/checkout");
            return;
        }
        String trimmedAddress = address != null ? address.trim() : "";
        boolean hasProvinceOrSaved = usedSavedAddress || (provinceName != null && !provinceName.trim().isEmpty());
        if (trimmedAddress.length() < 5
                || (!hasProvinceOrSaved && trimmedAddress.length() < 10)
                || !DistanceAndShippingUtil.hasValidLocationInput(provinceName, districtName, wardName, trimmedAddress, addrLat, addrLng)) {
            session.setAttribute("checkoutError", "Vui lòng chọn đầy đủ Tỉnh/Thành, Quận/Huyện, Phường/Xã và nhập địa chỉ giao hàng chi tiết trước khi đặt hàng!");
            response.sendRedirect(request.getContextPath() + "/checkout");
            return;
        }
        address = trimmedAddress;
        fullName = fullName.trim();
        phone = phone.trim();

        String streetForDist = (streetParam != null && !streetParam.trim().isEmpty()) ? streetParam.trim() : address;
        double distanceKm = DistanceAndShippingUtil.estimateDistance(provinceName, districtName, wardName, streetForDist, addrLat, addrLng);
        double shippingFee = 0.0;
        double shippingDiscount = 0.0;
        double finalShippingFee = 0.0;

        // TỰ ĐỘNG LƯU ĐỊA CHỈ VÀO SỔ ĐỊA CHỈ CHO KHÁCH ĐÃ CÓ TÀI KHOẢN
        if (user != null && !address.isEmpty()) {
            try {
                vn.edu.eaut.fruitables.dao.IUserAddressDAO userAddressDAO = new vn.edu.eaut.fruitables.dao.impl.UserAddressDAOImpl();
                List<vn.edu.eaut.fruitables.model.entity.UserAddressModel> existingAddrs = userAddressDAO.findByUserId(user.getId());
                boolean exists = false;
                if (existingAddrs != null) {
                    for (vn.edu.eaut.fruitables.model.entity.UserAddressModel ea : existingAddrs) {
                        if (ea.getFullAddress() != null && ea.getFullAddress().trim().equalsIgnoreCase(address)) {
                            exists = true;
                            break;
                        }
                    }
                }
                if (!exists) {
                    vn.edu.eaut.fruitables.model.entity.UserAddressModel newAddr = new vn.edu.eaut.fruitables.model.entity.UserAddressModel();
                    newAddr.setUserId(user.getId());
                    newAddr.setRecipientName(fullName);
                    newAddr.setPhone(phone);
                    newAddr.setProvince(provinceName != null ? provinceName.trim() : "");
                    newAddr.setDistrict(districtName != null ? districtName.trim() : "");
                    newAddr.setWard(wardName != null ? wardName.trim() : "");
                    newAddr.setStreetAddress(streetParam != null && !streetParam.trim().isEmpty() ? streetParam.trim() : address);
                    newAddr.setFullAddress(address);
                    newAddr.setIsDefault(existingAddrs == null || existingAddrs.isEmpty());
                    userAddressDAO.save(newAddr);
                }
            } catch (Exception ignored) {}
        }

        // 3. Xử lý giỏ hàng & tính toán đơn hàng
        if (cart != null && !cart.isEmpty()) {
            // 0. KIỂM TRA TỒN KHO THỰC TẾ (Ngăn chặn Overselling / Bán âm kho)
            ProductDAOImpl productDAO = new ProductDAOImpl();
            for (CartItemDTO item : cart.values()) {
                ProductModel p = productDAO.findById(item.getProductId());
                if (p == null || p.getStock() == null || p.getStock() < item.getQuantity()) {
                    session.setAttribute("orderError", "Sản phẩm \"" + item.getName() + "\" không đủ số lượng trong kho (chỉ còn " + (p != null && p.getStock() != null ? p.getStock() : 0) + "). Vui lòng điều chỉnh lại giỏ hàng!");
                    response.sendRedirect(request.getContextPath() + "/cart");
                    return;
                }
            }

            // 1. Tính tổng tiền hàng và tổng thuế VAT thực tế từ giỏ
            double subtotalGoods = 0;
            double totalTax = 0;
            int totalWeightGram = 0;
            boolean hasColdChain = false;
            boolean hasFragileGift = false;
            boolean hasFreeShippingProduct = false;

            for (CartItemDTO item : cart.values()) {
                subtotalGoods += item.getSubTotal();
                totalTax += item.getTaxAmount(); // Tiền thuế của từng món
                int itemWeight = (item.getWeightGram() != null && item.getWeightGram() > 0) ? item.getWeightGram() : 500;
                totalWeightGram += itemWeight * item.getQuantity();
                if ("COLD_CHAIN".equalsIgnoreCase(item.getStorageType())) hasColdChain = true;
                if ("FRAGILE_GIFT".equalsIgnoreCase(item.getStorageType())) hasFragileGift = true;
                if (Boolean.TRUE.equals(item.getIsFreeShipping())) hasFreeShippingProduct = true;
            }

            double totalAmount = subtotalGoods + totalTax;

            // 2. RE-VALIDATE VOUCHER TỪ CSDL ĐỂ CHỐNG GIAN LẬN GIÁ (Session Bleed Exploit)
            String appliedCoupon = (String) session.getAttribute("APPLIED_COUPON_CODE");
            double discountAmount = 0.0;
            boolean couponValid = false;
            String validatedCouponType = null;
            double validatedCouponValue = 0.0;

            if (appliedCoupon != null && !appliedCoupon.trim().isEmpty()) {
                String checkCouponSql = "SELECT c.*, p.name AS product_name FROM coupons c LEFT JOIN products p ON c.product_id = p.id WHERE c.code = ?";
                try (java.sql.Connection conn = vn.edu.eaut.fruitables.util.DBConnectionUtil.getConnection();
                     java.sql.PreparedStatement ps = conn.prepareStatement(checkCouponSql)) {
                    ps.setString(1, appliedCoupon.trim());
                    try (java.sql.ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            boolean status = rs.getBoolean("status");
                            java.sql.Timestamp startDate = rs.getTimestamp("start_date");
                            java.sql.Timestamp endDate = rs.getTimestamp("end_date");
                            int usageLimit = rs.getInt("usage_limit");
                            int usedCount = rs.getInt("used_count");
                            Long specificProductId = rs.getObject("product_id") != null ? rs.getLong("product_id") : null;
                            double minOrderValue = rs.getDouble("min_order_value");
                            String discountType = rs.getString("discount_type");
                            double discountValue = rs.getDouble("discount_value");
                            java.sql.Timestamp now = new java.sql.Timestamp(System.currentTimeMillis());

                            boolean isValid = status
                                    && (startDate == null || !now.before(startDate))
                                    && (endDate == null || !now.after(endDate))
                                    && (usageLimit <= 0 || usedCount < usageLimit)
                                    && (subtotalGoods >= minOrderValue);

                            if (isValid && specificProductId != null && !cart.containsKey(specificProductId)) {
                                isValid = false;
                            }

                            // Kiểm tra quyền sở hữu nếu là Voucher cá nhân (Lucky Spin / Claim)
                            if (isValid) {
                                try (java.sql.PreparedStatement psSpin = conn.prepareStatement("SELECT user_id FROM lucky_spin_history WHERE reward_code = ?")) {
                                    psSpin.setString(1, appliedCoupon.trim());
                                    try (java.sql.ResultSet rsSpin = psSpin.executeQuery()) {
                                        if (rsSpin.next()) {
                                            long ownerId = rsSpin.getLong("user_id");
                                            if (userId == null || userId != ownerId) {
                                                isValid = false;
                                            }
                                        }
                                    }
                                } catch (Exception ignored) {}
                            }
                            if (isValid) {
                                try (java.sql.PreparedStatement psClaim = conn.prepareStatement("SELECT user_id FROM order_claims WHERE compensation_voucher = ?")) {
                                    psClaim.setString(1, appliedCoupon.trim());
                                    try (java.sql.ResultSet rsClaim = psClaim.executeQuery()) {
                                        if (rsClaim.next() && rsClaim.getObject("user_id") != null) {
                                            long ownerId = rsClaim.getLong("user_id");
                                            if (userId == null || userId != ownerId) {
                                                isValid = false;
                                            }
                                        }
                                    }
                                } catch (Exception ignored) {}
                            }

                            if (isValid) {
                                couponValid = true;
                                validatedCouponType = discountType;
                                validatedCouponValue = discountValue;
                                if ("FREESHIP".equalsIgnoreCase(discountType)) {
                                    discountAmount = 0.0; // Đã trừ vào finalShippingFee
                                } else if (specificProductId != null) {
                                    CartItemDTO targetItem = cart.get(specificProductId);
                                    double itemTotal = targetItem.getSubTotal();
                                    if ("PERCENT".equalsIgnoreCase(discountType)) {
                                        discountAmount = (itemTotal * discountValue) / 100.0;
                                    } else {
                                        discountAmount = Math.min(discountValue, itemTotal);
                                    }
                                } else {
                                    if ("PERCENT".equalsIgnoreCase(discountType)) {
                                        discountAmount = (subtotalGoods * discountValue) / 100.0;
                                    } else {
                                        discountAmount = discountValue;
                                    }
                                }
                                discountAmount = Math.min(discountAmount, subtotalGoods);
                            }
                        }
                    }
                } catch (Exception e) {
                    e.printStackTrace();
                }
            }

            if (discountAmount > 0) {
                totalAmount -= discountAmount;
                if (totalAmount < 0) totalAmount = 0;
            }

            // Tính toán lại cước vận chuyển chính xác phía Server (tránh sai lệch hoặc giả mạo tham số client)
            ShippingCalculationResult shipResult = DistanceAndShippingUtil.calculateShipping(
                    distanceKm,
                    totalWeightGram,
                    hasColdChain,
                    hasFragileGift,
                    hasFreeShippingProduct,
                    subtotalGoods,
                    validatedCouponType,
                    validatedCouponValue
            );
            distanceKm = shipResult.distanceKm;
            shippingFee = shipResult.rawShippingFee;
            shippingDiscount = shipResult.shippingDiscount;
            finalShippingFee = shipResult.finalShippingFee;

            // Cộng tiền phí vận chuyển thực tế vào tổng tiền đơn hàng
            totalAmount += finalShippingFee;

            // Xử lý khung giờ giao hàng & ngày giao mong muốn
            String deliverySlot = request.getParameter("deliverySlot");
            if (deliverySlot == null || deliverySlot.trim().isEmpty()) {
                deliverySlot = "FAST_1_2H";
            }
            java.sql.Date deliveryDate = null;
            try {
                String dDate = request.getParameter("deliveryDate");
                if (dDate != null && !dDate.trim().isEmpty()) {
                    deliveryDate = java.sql.Date.valueOf(dDate.trim());
                }
            } catch (Exception ignored) {}

            // Xử lý Dùng Điểm Tích Lũy (Redeem Points)
            String usePointsParam = request.getParameter("usePoints");
            int usedPoints = 0;
            double pointsDiscount = 0.0;
            if (("1".equals(usePointsParam) || "true".equalsIgnoreCase(usePointsParam)) && user != null) {
                vn.edu.eaut.fruitables.dao.IUserDAO userDAO = new vn.edu.eaut.fruitables.dao.impl.UserDAOImpl();
                UserModel freshUser = userDAO.findById(user.getId());
                int available = (freshUser != null && freshUser.getPoints() != null) ? freshUser.getPoints() : 0;
                if (available > 0) {
                    int maxPointsCanUse = (int) (totalAmount / 100.0);
                    usedPoints = Math.min(available, maxPointsCanUse);
                    if (usedPoints > 0) {
                        pointsDiscount = usedPoints * 100.0;
                        totalAmount -= pointsDiscount;
                        if (totalAmount < 0) totalAmount = 0.0;

                        // Trừ điểm của user
                        try (java.sql.Connection conn = vn.edu.eaut.fruitables.util.DBConnectionUtil.getConnection();
                             java.sql.PreparedStatement ps = conn.prepareStatement("UPDATE users SET points = points - ? WHERE id = ?")) {
                            ps.setInt(1, usedPoints);
                            ps.setLong(2, user.getId());
                            ps.executeUpdate();
                        } catch (Exception ignored) {}
                    }
                }
            }

            // Sinh mã đơn hàng (VD: FRUIT-A1B2)
            String orderCode = "FRUIT-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase();

            // GẮN MÃ VOUCHER VÀO GHI CHÚ ĐƠN HÀNG ĐỂ PHỤC VỤ HOÀN VOUCHER KHI HỦY ĐƠN
            String finalNotes = notes != null ? notes.trim() : "";
            if (couponValid && appliedCoupon != null && !appliedCoupon.trim().isEmpty()) {
                finalNotes = finalNotes.isEmpty() ? "[VOUCHER:" + appliedCoupon.trim() + "]" : finalNotes + " [VOUCHER:" + appliedCoupon.trim() + "]";
            }
            if (cart.containsKey(99L)) {
                String giftNote = (String) session.getAttribute("CUSTOM_GIFT_BASKET_NOTE");
                if (giftNote != null && !giftNote.trim().isEmpty()) {
                    finalNotes = finalNotes.isEmpty() ? giftNote.trim() : finalNotes + " | " + giftNote.trim();
                }
            }

            // ĐÓNG GÓI MODEL ĐỂ GỌI SERVICE LƯU DB
            OrderModel newOrder = new OrderModel();
            newOrder.setOrderCode(orderCode);
            newOrder.setUserId(userId);
            newOrder.setRecipientName(fullName);
            newOrder.setCustomerEmail(email);
            newOrder.setOrderNotes(finalNotes);
            newOrder.setTotalAmount(totalAmount);
            newOrder.setShippingFee(shippingFee);
            newOrder.setDistanceKm(distanceKm);
            newOrder.setShippingDiscount(shippingDiscount);
            newOrder.setShippingAddress(address);
            newOrder.setPhone(phone);
            newOrder.setPaymentMethod(paymentMethod);
            newOrder.setStatus("PENDING"); // Đơn hàng mới luôn là PENDING
            newOrder.setDeliverySlot(deliverySlot);
            newOrder.setDeliveryDate(deliveryDate);
            newOrder.setUsedPoints(usedPoints);
            newOrder.setPointsDiscount(pointsDiscount);

            // LƯU DB: Gọi tầng service lưu Order và Order_Details
            OrderModel savedOrder = orderService.createOrder(newOrder, cart);

            if (savedOrder != null) {
                // Ghi log giao dịch trừ điểm nếu có
                if (usedPoints > 0 && userId != null) {
                    try (java.sql.Connection conn = vn.edu.eaut.fruitables.util.DBConnectionUtil.getConnection();
                         java.sql.PreparedStatement ps = conn.prepareStatement("INSERT INTO point_transactions (user_id, order_id, points_amount, transaction_type, description) VALUES (?, ?, ?, 'REDEEM', ?)")) {
                        ps.setLong(1, userId);
                        ps.setLong(2, savedOrder.getId());
                        ps.setInt(3, usedPoints);
                        ps.setString(4, "Dùng " + usedPoints + " điểm giảm " + String.format("%,.0f", pointsDiscount) + "đ cho đơn #" + orderCode);
                        ps.executeUpdate();
                    } catch (Exception ignored) {}
                }

                if (userId != null) {
                    try {
                        vn.edu.eaut.fruitables.dao.INotificationDAO notificationDAO = new vn.edu.eaut.fruitables.dao.impl.NotificationDAOImpl();
                        notificationDAO.createNotification(
                                userId,
                                savedOrder.getId(),
                                orderCode,
                                "Đặt hàng thành công: " + orderCode,
                                "Đơn hàng của bạn đã được tiếp nhận và đang chờ xác nhận từ Fruitables. Cảm ơn bạn!",
                                "ORDER_PENDING"
                        );
                    } catch (Exception ignored) {}
                }

                // TRỪ TỒN KHO AN TOÀN (GREATEST 0 ĐỂ CHỐNG ÂM KHO)
                for (CartItemDTO item : cart.values()) {
                    productDAO.update("UPDATE products SET stock = GREATEST(0, stock - ?) WHERE id = ?", item.getQuantity(), item.getProductId());
                }

                // TĂNG SỐ LƯỢT ĐÃ DÙNG CHO VOUCHER (NẾU HỢP LỆ)
                if (couponValid && appliedCoupon != null && !appliedCoupon.trim().isEmpty()) {
                    productDAO.update("UPDATE coupons SET used_count = used_count + 1 WHERE code = ?", appliedCoupon.trim());
                    try {
                        productDAO.update("UPDATE lucky_spin_history SET is_used = TRUE, used_at = CURRENT_TIMESTAMP WHERE reward_code = ?", appliedCoupon.trim());
                    } catch (Exception ignored) {}
                }

                // TẶNG THÊM 1 LƯỢT QUAY MAY MẮN KHI ĐẶT HÀNG THÀNH CÔNG
                if (userId != null) {
                    try {
                        vn.edu.eaut.fruitables.service.ILuckySpinService luckySpinService = new vn.edu.eaut.fruitables.service.impl.LuckySpinServiceImpl();
                        luckySpinService.grantUserSpins(userId, 1);
                    } catch (Exception ignored) {}
                }

                // DỌN DẸP BẢNG CART_ITEMS TRONG DATABASE CHO USER
                if (userId != null) {
                    try (java.sql.Connection conn = vn.edu.eaut.fruitables.util.DBConnectionUtil.getConnection();
                         java.sql.PreparedStatement psDelCart = conn.prepareStatement("DELETE FROM cart_items WHERE user_id = ?")) {
                        psDelCart.setLong(1, userId);
                        psDelCart.executeUpdate();
                    } catch (Exception ignored) {}
                }

                // XÓA GIỎ HÀNG VÀ DỌN DẸP DỮ LIỆU SESSION
                session.removeAttribute("CART");
                session.removeAttribute("CART_TOTAL_ITEMS");
                session.removeAttribute("DISCOUNT_AMOUNT");
                session.removeAttribute("APPLIED_COUPON_CODE");
                session.removeAttribute("COUPON_MESSAGE");
                session.removeAttribute("SHIPPING_DISTANCE_KM");
                session.removeAttribute("SHIPPING_RAW_FEE");
                session.removeAttribute("SHIPPING_DISCOUNT");
                session.removeAttribute("SHIPPING_FINAL_FEE");
                session.removeAttribute("APPLIED_COUPON_TYPE");

                // RẼ NHÁNH LOGIC THEO PHƯƠNG THỨC THANH TOÁN
                if ("COD".equals(paymentMethod)) {
                    session.setAttribute("orderSuccess", "Đặt hàng thành công! Mã đơn: " + orderCode + " (Thanh toán khi nhận hàng)");
                    response.sendRedirect(request.getContextPath() + "/home");
                } else if ("MOMO".equals(paymentMethod)) {
                    // Nếu là MOMO -> Chuyển sang trang quét mã QR MoMo
                    session.setAttribute("PENDING_ORDER_CODE", orderCode);
                    session.setAttribute("PENDING_TOTAL_AMOUNT", totalAmount);
                    session.setAttribute("PENDING_METHOD", "MOMO");
                    response.sendRedirect(request.getContextPath() + "/momo-payment");
                } else {
                    // Nếu là VNPAY -> Chuyển sang Servlet tạo Link thanh toán thật
                    session.setAttribute("PENDING_ORDER_CODE", orderCode);
                    session.setAttribute("PENDING_TOTAL_AMOUNT", totalAmount);
                    session.setAttribute("PENDING_METHOD", paymentMethod);
                    response.sendRedirect(request.getContextPath() + "/create-vnpay-payment");
                }
            } else {
                // Nếu lưu DB thất bại
                response.sendRedirect(request.getContextPath() + "/cart?message=Error");
            }
        } else {
            response.sendRedirect(request.getContextPath() + "/cart");
        }
    }
}