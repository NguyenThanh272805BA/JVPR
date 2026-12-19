package vn.edu.eaut.fruitables.controller.web;

import vn.edu.eaut.fruitables.model.dto.CartItemDTO;
import vn.edu.eaut.fruitables.model.entity.ProductModel;
import vn.edu.eaut.fruitables.service.IProductService;
import vn.edu.eaut.fruitables.service.impl.ProductServiceImpl;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.util.HashMap;
import java.util.Map;

@WebServlet(urlPatterns = {"/cart"})
public class CartServlet extends HttpServlet {

    // Khai báo Service để lấy dữ liệu sản phẩm từ CSDL
    private IProductService productService;

    public CartServlet() {
        this.productService = new ProductServiceImpl();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        // Chuyển hướng đến trang giao diện giỏ hàng
        request.getRequestDispatcher("/WEB-INF/views/web/cart.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String action = request.getParameter("action");
        HttpSession session = request.getSession();

        // Lấy giỏ hàng từ Session. Nếu chưa có thì tạo mới một HashMap
        @SuppressWarnings("unchecked")
        Map<Long, CartItemDTO> cart = (Map<Long, CartItemDTO>) session.getAttribute("CART");
        if (cart == null) {
            cart = new HashMap<>();
        }

        try {
            Long productId = Long.parseLong(request.getParameter("productId"));

            if ("add".equals(action)) {
                // SỬ DỤNG DỮ LIỆU THẬT: Truy vấn sản phẩm từ DB
                ProductModel product = productService.findById(productId);

                if (product != null) {
                    // Kiểm tra tồn kho: Nếu hết hàng -> Chuyển hướng sang shop kèm thông báo
                    if (product.getStock() != null && product.getStock() <= 0) {
                        session.setAttribute("OUT_OF_STOCK_PRODUCT_NAME", product.getName());
                        response.sendRedirect(request.getContextPath() + "/shop?outOfStock=1");
                        return;
                    }

                    int qtyToAdd = 1;
                    String qtyParam = request.getParameter("quantity");
                    if (qtyParam != null && !qtyParam.trim().isEmpty()) {
                        try {
                            qtyToAdd = Math.max(1, Integer.parseInt(qtyParam.trim()));
                        } catch (Exception ignored) {}
                    }

                    Double actualPrice = (product.getDiscountPrice() != null && product.getDiscountPrice() > 0)
                            ? product.getDiscountPrice() : product.getPrice();
                    Integer availableStock = product.getStock();

                    if (cart.containsKey(productId)) {
                        // Đã có trong giỏ -> Kiểm tra tổng số lượng không vượt quá tồn kho thực tế
                        CartItemDTO existingItem = cart.get(productId);
                        existingItem.setOrigin(product.getOrigin());
                        existingItem.setCertification(product.getCertification());
                        int requestedTotal = existingItem.getQuantity() + qtyToAdd;
                        if (availableStock != null && requestedTotal > availableStock) {
                            existingItem.setQuantity(availableStock);
                            session.setAttribute("ORDER_MESSAGE_ERROR",
                                    "Sản phẩm \"" + product.getName() + "\" chỉ còn " + availableStock + " trong kho. Số lượng trong giỏ đã được giữ ở mức tối đa!");
                        } else {
                            existingItem.setQuantity(requestedTotal);
                        }
                    } else {
                        if (availableStock != null && qtyToAdd > availableStock) {
                            qtyToAdd = availableStock;
                            session.setAttribute("ORDER_MESSAGE_ERROR",
                                    "Sản phẩm \"" + product.getName() + "\" chỉ còn " + availableStock + " trong kho. Đã thêm tối đa số lượng hiện có!");
                        }
                        CartItemDTO newItem = new CartItemDTO(
                                product.getId(),
                                product.getName(),
                                product.getImageUrl(),
                                actualPrice,
                                qtyToAdd,
                                product.getTaxRate() != null ? product.getTaxRate() : 0.0,
                                product.getWeightGram() != null ? product.getWeightGram() : 500,
                                product.getStorageType() != null ? product.getStorageType() : "NORMAL",
                                Boolean.TRUE.equals(product.getIsFreeShipping())
                        );
                        newItem.setOrigin(product.getOrigin());
                        newItem.setCertification(product.getCertification());
                        cart.put(productId, newItem);
                    }
                }
            } else if ("update".equals(action)) {
                // Cập nhật số lượng (dùng khi khách bấm nút +/- trong giỏ)
                int quantity = Integer.parseInt(request.getParameter("quantity"));
                if (cart.containsKey(productId)) {
                    if (quantity <= 0) {
                        cart.remove(productId);
                    } else {
                        ProductModel product = productService.findById(productId);
                        if (product != null && product.getStock() != null && quantity > product.getStock()) {
                            int capped = Math.max(0, product.getStock());
                            if (capped == 0) {
                                cart.remove(productId);
                            } else {
                                cart.get(productId).setQuantity(capped);
                            }
                            session.setAttribute("ORDER_MESSAGE_ERROR",
                                    "Sản phẩm \"" + product.getName() + "\" chỉ còn " + capped + " trong kho!");
                        } else {
                            cart.get(productId).setQuantity(quantity);
                        }
                    }
                }
                // CHỐNG GIAN LẬN VOUCHER (Session Bleed): Hủy voucher cũ nếu thay đổi giỏ hàng
                if (session.getAttribute("APPLIED_COUPON_CODE") != null) {
                    session.removeAttribute("DISCOUNT_AMOUNT");
                    session.removeAttribute("APPLIED_COUPON_CODE");
                    session.removeAttribute("APPLIED_COUPON_TYPE");
                    session.removeAttribute("COUPON_MESSAGE");
                    session.removeAttribute("SHIPPING_DISCOUNT");
                    session.setAttribute("COUPON_ERROR", "Giỏ hàng đã thay đổi. Vui lòng áp dụng lại mã giảm giá nếu đơn hàng vẫn thỏa mãn điều kiện!");
                }
            } else if ("remove".equals(action)) {
                // Xóa hẳn khỏi giỏ
                cart.remove(productId);
                // CHỐNG GIAN LẬN VOUCHER (Session Bleed): Hủy voucher cũ khi xóa món khỏi giỏ
                if (session.getAttribute("APPLIED_COUPON_CODE") != null) {
                    session.removeAttribute("DISCOUNT_AMOUNT");
                    session.removeAttribute("APPLIED_COUPON_CODE");
                    session.removeAttribute("APPLIED_COUPON_TYPE");
                    session.removeAttribute("COUPON_MESSAGE");
                    session.removeAttribute("SHIPPING_DISCOUNT");
                    session.setAttribute("COUPON_ERROR", "Giỏ hàng đã thay đổi. Vui lòng áp dụng lại mã giảm giá nếu đơn hàng vẫn thỏa mãn điều kiện!");
                }
            }

            // Lưu lại giỏ hàng vào Session
            session.setAttribute("CART", cart);

            // Tính toán tổng số lượng item để hiển thị trên icon Navbar
            int totalItems = cart.values().stream().mapToInt(CartItemDTO::getQuantity).sum();
            session.setAttribute("CART_TOTAL_ITEMS", totalItems);

            // ĐỒNG BỘ GIỎ HÀNG VÀO DATABASE CHO USER ĐÃ ĐĂNG NHẬP
            vn.edu.eaut.fruitables.model.entity.UserModel user = (vn.edu.eaut.fruitables.model.entity.UserModel) session.getAttribute("USERMODEL");
            if (user != null && productId != null) {
                syncCartItemToDB(user.getId(), productId, action, cart);
            }

        } catch (Exception e) {
            e.printStackTrace();
        }

        // Sau khi xử lý POST, dùng sendRedirect để tránh lỗi "Submit lại form" khi F5
        response.sendRedirect(request.getContextPath() + "/cart");
    }

    private void syncCartItemToDB(Long userId, Long productId, String action, Map<Long, CartItemDTO> cart) {
        try (java.sql.Connection conn = vn.edu.eaut.fruitables.util.DBConnectionUtil.getConnection()) {
            String delSql = "DELETE FROM cart_items WHERE user_id = ? AND product_id = ?";
            try (java.sql.PreparedStatement psDel = conn.prepareStatement(delSql)) {
                psDel.setLong(1, userId);
                psDel.setLong(2, productId);
                psDel.executeUpdate();
            }
            if (!"remove".equals(action) && cart.containsKey(productId)) {
                CartItemDTO item = cart.get(productId);
                if (item != null && item.getQuantity() > 0) {
                    String insertSql = "INSERT INTO cart_items (user_id, product_id, quantity) VALUES (?, ?, ?)";
                    try (java.sql.PreparedStatement psIns = conn.prepareStatement(insertSql)) {
                        psIns.setLong(1, userId);
                        psIns.setLong(2, productId);
                        psIns.setInt(3, item.getQuantity());
                        psIns.executeUpdate();
                    }
                }
            }
        } catch (Exception ignored) {}
    }
}