package vn.edu.eaut.fruitables.controller.web;

import vn.edu.eaut.fruitables.model.entity.OrderModel;
import vn.edu.eaut.fruitables.service.IOrderService;
import vn.edu.eaut.fruitables.service.impl.OrderServiceImpl;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.List;

@WebServlet(urlPatterns = {"/guest-tracking"})
public class GuestOrderTrackingServlet extends HttpServlet {

    private IOrderService orderService;

    public GuestOrderTrackingServlet() {
        this.orderService = new OrderServiceImpl();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.getRequestDispatcher("/WEB-INF/views/web/guest-order-tracking.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String phone = request.getParameter("phone");
        String orderCode = request.getParameter("orderCode");

        // BẢO MẬT: Bắt buộc cung cấp ĐỒNG THỜI cả Số điện thoại VÀ Mã đơn hàng
        if (phone == null || phone.trim().isEmpty() || orderCode == null || orderCode.trim().isEmpty()) {
            request.setAttribute("trackingError", "Để bảo mật thông tin đơn hàng, quý khách vui lòng nhập đầy đủ cả Số điện thoại và Mã đơn hàng!");
            request.setAttribute("searched", false);
            request.getRequestDispatcher("/WEB-INF/views/web/guest-order-tracking.jsp").forward(request, response);
            return;
        }

        // Gọi DB tìm kiếm
        List<OrderModel> foundOrders = orderService.findByPhoneOrOrderCode(phone.trim(), orderCode.trim());

        // Lưu danh sách ID đơn khách vãng lai đã xác thực SĐT + Mã đơn vào session để cho phép gửi yêu cầu Đổi trả 1 đổi 1
        if (foundOrders != null && !foundOrders.isEmpty()) {
            javax.servlet.http.HttpSession session = request.getSession();
            @SuppressWarnings("unchecked")
            java.util.Set<Long> verifiedIds = (java.util.Set<Long>) session.getAttribute("VERIFIED_GUEST_ORDER_IDS");
            if (verifiedIds == null) {
                verifiedIds = new java.util.HashSet<>();
            }
            for (OrderModel o : foundOrders) {
                if (o.getId() != null) {
                    verifiedIds.add(o.getId());
                }
            }
            session.setAttribute("VERIFIED_GUEST_ORDER_IDS", verifiedIds);
        }

        request.setAttribute("foundOrders", foundOrders);
        request.setAttribute("searched", true);

        request.getRequestDispatcher("/WEB-INF/views/web/guest-order-tracking.jsp").forward(request, response);
    }
}