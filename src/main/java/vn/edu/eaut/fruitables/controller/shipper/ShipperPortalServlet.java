package vn.edu.eaut.fruitables.controller.shipper;

import com.google.gson.Gson;
import vn.edu.eaut.fruitables.dao.IOrderDAO;
import vn.edu.eaut.fruitables.dao.IShipperDAO;
import vn.edu.eaut.fruitables.dao.IShipperDeliveryDAO;
import vn.edu.eaut.fruitables.dao.impl.OrderDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.ShipperDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.ShipperDeliveryDAOImpl;
import vn.edu.eaut.fruitables.model.entity.OrderModel;
import vn.edu.eaut.fruitables.model.entity.ShipperModel;
import vn.edu.eaut.fruitables.model.entity.UserModel;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/shipper/portal", "/shipper/my-orders"})
public class ShipperPortalServlet extends HttpServlet {

    private final IShipperDAO shipperDAO = new ShipperDAOImpl();
    private final IShipperDeliveryDAO shipperDeliveryDAO = new ShipperDeliveryDAOImpl();
    private final IOrderDAO orderDAO = new OrderDAOImpl();
    private final Gson gson = new Gson();

    private Long parseLongOrNull(String val) {
        if (val == null || val.trim().isEmpty()) return null;
        try {
            return Long.parseLong(val.trim());
        } catch (NumberFormatException e) {
            return null;
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        UserModel user = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;
        boolean isSuperAdmin = (user != null && user.getRoleId() != null && user.getRoleId() == 1);

        Long shipperId = null;
        ShipperModel currentShipper = null;

        // 1. Xác định Shipper đang đăng nhập
        if (user != null) {
            currentShipper = shipperDAO.findByUserId(user.getId());
            if (currentShipper != null) {
                shipperId = currentShipper.getId();
            }
        }

        // Chỉ Super Admin (Role 1) mới được quyền xem theo ?shipperId bất kỳ hoặc fallback danh sách shipper
        if (isSuperAdmin) {
            Long customId = parseLongOrNull(request.getParameter("shipperId"));
            if (customId != null) {
                ShipperModel customShipper = shipperDAO.findById(customId);
                if (customShipper != null) {
                    currentShipper = customShipper;
                    shipperId = customShipper.getId();
                }
            }
            if (currentShipper == null) {
                List<ShipperModel> allShippers = shipperDAO.findAll();
                if (allShippers != null && !allShippers.isEmpty()) {
                    currentShipper = allShippers.get(0);
                    shipperId = currentShipper.getId();
                }
            }
        }

        String tab = request.getParameter("tab");
        if (tab == null || tab.trim().isEmpty()) {
            tab = "SHIPPING";
        }
        String keyword = request.getParameter("keyword");

        // 2. Lấy danh sách đơn hàng được gán cho Shipper (tránh trả về toàn bộ DB nếu shipperId null)
        List<OrderModel> orders = (shipperId != null)
                ? shipperDeliveryDAO.findOrdersByShipper(shipperId, tab, keyword)
                : Collections.emptyList();

        // 3. Thống kê ca trực
        Map<String, Object> shiftSummary = (shipperId != null)
                ? shipperDeliveryDAO.getShipperShiftSummary(shipperId)
                : new HashMap<>();

        // 4. Danh sách tài xế (chỉ Super Admin mới thấy đầy đủ để chuyển ca)
        List<ShipperModel> allShippers = isSuperAdmin
                ? shipperDAO.findAll()
                : (currentShipper != null ? Collections.singletonList(currentShipper) : Collections.emptyList());

        request.setAttribute("currentShipper", currentShipper);
        request.setAttribute("orders", orders);
        request.setAttribute("shiftSummary", shiftSummary);
        request.setAttribute("activeTab", tab);
        request.setAttribute("keyword", keyword);
        request.setAttribute("allShippers", allShippers);

        request.getRequestDispatcher("/WEB-INF/views/shipper/portal.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setContentType("application/json; charset=UTF-8");
        response.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        UserModel user = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;
        if (user == null || user.getRoleId() == null || (user.getRoleId() != 1 && user.getRoleId() != 4)) {
            response.setStatus(HttpServletResponse.SC_FORBIDDEN);
            Map<String, Object> err = new HashMap<>();
            err.put("success", false);
            err.put("message", "Bạn không có quyền thực hiện thao tác này.");
            response.getWriter().write(gson.toJson(err));
            return;
        }

        boolean isSuperAdmin = (user.getRoleId() == 1);
        ShipperModel ownShipper = shipperDAO.findByUserId(user.getId());
        if (!isSuperAdmin && ownShipper == null) {
            response.setStatus(HttpServletResponse.SC_FORBIDDEN);
            Map<String, Object> err = new HashMap<>();
            err.put("success", false);
            err.put("message", "Tài khoản chưa liên kết hồ sơ Shipper hợp lệ.");
            response.getWriter().write(gson.toJson(err));
            return;
        }

        String action = request.getParameter("action");
        Long orderId = parseLongOrNull(request.getParameter("orderId"));

        Map<String, Object> result = new HashMap<>();
        boolean success = false;
        String message = "";

        try {
            // Kiểm tra quyền sở hữu đơn hàng & trạng thái hợp lệ cho các thao tác trên 1 đơn cụ thể
            if ("deliver_success".equals(action) || "report_failure".equals(action)
                    || "reschedule".equals(action) || "return_stock".equals(action)) {
                if (orderId == null) {
                    response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                    result.put("success", false);
                    result.put("message", "Thiếu hoặc sai định dạng mã đơn hàng.");
                    response.getWriter().write(gson.toJson(result));
                    return;
                }
                OrderModel targetOrder = orderDAO.findById(orderId);
                if (targetOrder == null) {
                    response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                    result.put("success", false);
                    result.put("message", "Không tìm thấy đơn hàng #" + orderId);
                    response.getWriter().write(gson.toJson(result));
                    return;
                }
                if (!isSuperAdmin && (targetOrder.getShipperId() == null || !targetOrder.getShipperId().equals(ownShipper.getId()))) {
                    response.setStatus(HttpServletResponse.SC_FORBIDDEN);
                    result.put("success", false);
                    result.put("message", "Bạn không có quyền cập nhật đơn hàng của Shipper khác!");
                    response.getWriter().write(gson.toJson(result));
                    return;
                }
                String st = targetOrder.getStatus() != null ? targetOrder.getStatus().toUpperCase() : "";
                if ("deliver_success".equals(action) || "report_failure".equals(action)) {
                    if (!"SHIPPING".equals(st) && !"FAILED".equals(st)) {
                        response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                        result.put("success", false);
                        result.put("message", "Chỉ có thể cập nhật giao hàng cho đơn đang ở trạng thái SHIPPING hoặc FAILED.");
                        response.getWriter().write(gson.toJson(result));
                        return;
                    }
                } else if ("return_stock".equals(action)) {
                    if ("DELIVERED".equals(st) || "COMPLETED".equals(st) || "CANCELLED".equals(st)) {
                        response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                        result.put("success", false);
                        result.put("message", "Không thể hoàn kho đơn đã giao thành công hoặc đã hủy.");
                        response.getWriter().write(gson.toJson(result));
                        return;
                    }
                }
            }

            if ("deliver_success".equals(action)) {
                String notes = request.getParameter("notes");
                String codMethod = request.getParameter("codMethod");
                String txRef = request.getParameter("txRef");
                success = shipperDeliveryDAO.markDeliveredSuccessfully(orderId, notes, codMethod, txRef);
                message = success ? "Xác nhận giao thành công đơn hàng #" + orderId : "Không thể cập nhật trạng thái đơn hàng!";

            } else if ("submit_settlement".equals(action)) {
                Long shipperId = isSuperAdmin ? parseLongOrNull(request.getParameter("shipperId")) : ownShipper.getId();
                if (shipperId == null && orderId == null) {
                    message = "Thiếu thông tin Shipper hoặc đơn hàng cần đối soát!";
                } else {
                    String settlementNote = request.getParameter("settlementNote");
                    success = shipperDeliveryDAO.submitCodSettlement(shipperId, orderId, settlementNote);
                    message = success
                            ? "Đã gửi xác nhận nộp tiền COD về cửa hàng! Chờ Admin đối soát."
                            : "Không có đơn COD chưa đối soát nào để gửi xác nhận!";
                }

            } else if ("report_failure".equals(action)) {
                String reason = request.getParameter("reason");
                String notes = request.getParameter("notes");
                int attempts = 1;
                try {
                    String attStr = request.getParameter("attempts");
                    if (attStr != null && !attStr.trim().isEmpty()) attempts = Integer.parseInt(attStr.trim());
                } catch (Exception ignored) {}

                success = shipperDeliveryDAO.updateFailureReasonAndNotes(orderId, reason, notes, attempts);
                message = success ? "Đã ghi nhận giao thất bại cho đơn #" + orderId : "Lỗi khi cập nhật lý do thất bại!";

            } else if ("reschedule".equals(action)) {
                String deliveryTime = request.getParameter("deliveryTime");
                String notes = request.getParameter("notes");
                Long shipperId = isSuperAdmin ? parseLongOrNull(request.getParameter("shipperId")) : ownShipper.getId();

                success = shipperDeliveryDAO.scheduleRetryDelivery(orderId, shipperId, deliveryTime, notes);
                message = success ? "Đã lên lịch hẹn giao lại cho đơn #" + orderId : "Không thể hẹn lịch giao lại!";

            } else if ("return_stock".equals(action)) {
                String notes = request.getParameter("notes");
                success = shipperDeliveryDAO.markReturnedToStock(orderId, notes);
                message = success ? "Đã hoàn hàng về kho thành công cho đơn #" + orderId : "Không thể hoàn đơn về kho!";

            } else if ("toggle_status".equals(action)) {
                Long targetShipperId = isSuperAdmin ? parseLongOrNull(request.getParameter("shipperId")) : ownShipper.getId();
                String status = request.getParameter("status");
                if (targetShipperId != null && status != null
                        && ("AVAILABLE".equals(status) || "BUSY".equals(status) || "OFFLINE".equals(status))) {
                    shipperDAO.updateStatus(targetShipperId, status);
                    success = true;
                    message = "Đã cập nhật trạng thái làm việc thành " + status;
                } else {
                    message = "Trạng thái làm việc không hợp lệ!";
                }
            } else {
                message = "Hành động không hợp lệ!";
            }
        } catch (Exception e) {
            e.printStackTrace();
            success = false;
            message = "Lỗi xử lý hệ thống: " + e.getMessage();
        }

        result.put("success", success);
        result.put("message", message);

        String isAjax = request.getHeader("X-Requested-With");
        if ("XMLHttpRequest".equalsIgnoreCase(isAjax) || "true".equalsIgnoreCase(request.getParameter("ajax"))) {
            response.getWriter().write(gson.toJson(result));
        } else {
            String tab = request.getParameter("currentTab");
            if (tab == null || tab.isEmpty()) tab = "SHIPPING";
            response.sendRedirect(request.getContextPath() + "/shipper/portal?tab=" + tab + "&msg=" + java.net.URLEncoder.encode(message, "UTF-8"));
        }
    }
}
