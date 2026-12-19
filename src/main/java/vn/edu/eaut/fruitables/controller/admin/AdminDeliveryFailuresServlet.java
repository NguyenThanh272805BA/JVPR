package vn.edu.eaut.fruitables.controller.admin;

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
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/admin/delivery-failures", "/shipper/failures"})
public class AdminDeliveryFailuresServlet extends HttpServlet {

    private final IShipperDeliveryDAO shipperDeliveryDAO = new ShipperDeliveryDAOImpl();
    private final IShipperDAO shipperDAO = new ShipperDAOImpl();
    private final IOrderDAO orderDAO = new OrderDAOImpl();
    private final Gson gson = new Gson();

    private void writeJson(HttpServletResponse response, boolean success, String message) throws IOException {
        Map<String, Object> body = new HashMap<>();
        body.put("success", success);
        body.put("message", message);
        response.getWriter().write(gson.toJson(body));
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        UserModel user = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;
        boolean isShipperRole = (user != null && user.getRoleId() != null && user.getRoleId() == 4);
        String baseActionPath = isShipperRole ? "/shipper/failures" : "/admin/delivery-failures";

        String shipperIdStr = request.getParameter("shipperId");
        String reason = request.getParameter("reason");
        String status = request.getParameter("status");
        String startDate = request.getParameter("startDate");
        String endDate = request.getParameter("endDate");
        String keyword = request.getParameter("keyword");

        Long shipperId = null;
        ShipperModel ownShipper = null;
        if (isShipperRole) {
            ownShipper = shipperDAO.findByUserId(user.getId());
            shipperId = (ownShipper != null) ? ownShipper.getId() : -1L;
        } else {
            try {
                if (shipperIdStr != null && !shipperIdStr.trim().isEmpty() && !"ALL".equalsIgnoreCase(shipperIdStr)) {
                    shipperId = Long.parseLong(shipperIdStr.trim());
                }
            } catch (Exception ignored) {}
        }

        List<OrderModel> failedOrders = shipperDeliveryDAO.findFailedAndReturnedOrders(
                shipperId, reason, status, startDate, endDate, keyword
        );

        Map<String, Object> stats = shipperDeliveryDAO.getFailedDeliveryStats(shipperId, startDate, endDate);
        List<ShipperModel> shippers = isShipperRole
                ? (ownShipper != null ? Collections.singletonList(ownShipper) : Collections.emptyList())
                : shipperDAO.findAll();

        List<Map<String, Object>> shipperCodSummaries = shipperDeliveryDAO.getShipperCodSummaryList();
        if (isShipperRole && shipperCodSummaries != null) {
            List<Map<String, Object>> filtered = new ArrayList<>();
            for (Map<String, Object> row : shipperCodSummaries) {
                Object sid = row.get("shipperId");
                if (sid != null && shipperId != null && String.valueOf(sid).equals(String.valueOf(shipperId))) {
                    filtered.add(row);
                }
            }
            shipperCodSummaries = filtered;
        }
        List<OrderModel> codSettlementOrders = shipperDeliveryDAO.findCodOrdersForSettlement(shipperId, "ALL");

        request.setAttribute("isShipperView", isShipperRole);
        request.setAttribute("baseActionPath", baseActionPath);
        request.setAttribute("orders", failedOrders);
        request.setAttribute("stats", stats);
        request.setAttribute("shippers", shippers);
        request.setAttribute("shipperCodSummaries", shipperCodSummaries);
        request.setAttribute("codSettlementOrders", codSettlementOrders);
        request.setAttribute("selectedShipperId", shipperId != null ? shipperId : 0L);
        request.setAttribute("selectedReason", reason != null ? reason : "ALL");
        request.setAttribute("selectedStatus", status != null ? status : "ALL");
        request.setAttribute("startDate", startDate != null ? startDate : "");
        request.setAttribute("endDate", endDate != null ? endDate : "");
        request.setAttribute("keyword", keyword != null ? keyword : "");

        request.getRequestDispatcher("/WEB-INF/views/admin/delivery-failures.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setContentType("application/json; charset=UTF-8");

        HttpSession session = request.getSession(false);
        UserModel user = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;
        boolean isAdminOrSale = (user != null && user.getRoleId() != null && (user.getRoleId() == 1 || user.getRoleId() == 2));
        boolean isShipperRole = (user != null && user.getRoleId() != null && user.getRoleId() == 4);
        String baseActionPath = isShipperRole ? "/shipper/failures" : "/admin/delivery-failures";

        boolean isAjax = "XMLHttpRequest".equalsIgnoreCase(request.getHeader("X-Requested-With"))
                || "true".equalsIgnoreCase(request.getParameter("ajax"))
                || (request.getHeader("Accept") != null && request.getHeader("Accept").contains("application/json"));

        if (!isAdminOrSale && !isShipperRole) {
            response.setStatus(HttpServletResponse.SC_FORBIDDEN);
            if (isAjax) {
                writeJson(response, false, "Từ chối truy cập!");
            } else {
                response.sendRedirect(request.getContextPath() + "/login?message=PleaseLoginAdmin");
            }
            return;
        }

        String action = request.getParameter("action");
        String orderIdStr = request.getParameter("orderId");

        // Chỉ Admin (1) / Sale (2) mới có quyền duyệt đối soát COD
        if ("confirmCodSettlement".equalsIgnoreCase(action)) {
            if (!isAdminOrSale) {
                response.setStatus(HttpServletResponse.SC_FORBIDDEN);
                if (isAjax) {
                    writeJson(response, false, "Chỉ Quản trị viên mới có quyền duyệt đối soát COD!");
                } else {
                    response.sendRedirect(request.getContextPath() + "/shipper/failures?error=forbidden");
                }
                return;
            }
            try {
                Long targetOrderId = (orderIdStr != null && !orderIdStr.trim().isEmpty()) ? Long.parseLong(orderIdStr.trim()) : null;
                String shipperIdStr = request.getParameter("shipperId");
                Long targetShipperId = (shipperIdStr != null && !shipperIdStr.trim().isEmpty()) ? Long.parseLong(shipperIdStr.trim()) : null;
                String adminNote = request.getParameter("adminNote");
                boolean ok = shipperDeliveryDAO.confirmCodSettlementByAdmin(targetShipperId, targetOrderId, adminNote);
                String msg = ok ? "Đã đối soát & xác nhận thu đủ tiền COD thành công!" : "Không có đơn COD nào cần đối soát!";
                if (isAjax) {
                    writeJson(response, ok, msg);
                } else {
                    response.sendRedirect(request.getContextPath() + baseActionPath + "?msg=cod_settled");
                }
            } catch (Exception e) {
                e.printStackTrace();
                if (isAjax) {
                    writeJson(response, false, "Lỗi đối soát: " + e.getMessage());
                } else {
                    response.sendRedirect(request.getContextPath() + baseActionPath + "?error=exception");
                }
            }
            return;
        }

        if (orderIdStr == null || orderIdStr.trim().isEmpty()) {
            if (isAjax) {
                writeJson(response, false, "Thiếu mã đơn hàng!");
            } else {
                response.sendRedirect(request.getContextPath() + baseActionPath + "?error=missing_id");
            }
            return;
        }

        try {
            long orderId = Long.parseLong(orderIdStr.trim());
            ShipperModel ownShipper = isShipperRole ? shipperDAO.findByUserId(user.getId()) : null;
            if (isShipperRole) {
                OrderModel targetOrder = orderDAO.findById(orderId);
                if (ownShipper == null || targetOrder == null
                        || targetOrder.getShipperId() == null
                        || !targetOrder.getShipperId().equals(ownShipper.getId())) {
                    response.setStatus(HttpServletResponse.SC_FORBIDDEN);
                    if (isAjax) {
                        writeJson(response, false, "Bạn chỉ có quyền thao tác trên đơn hàng được phân công cho mình!");
                    } else {
                        response.sendRedirect(request.getContextPath() + baseActionPath + "?error=forbidden");
                    }
                    return;
                }
            }

            boolean success = false;
            String message = "Thao tác thành công!";

            if ("scheduleRetry".equalsIgnoreCase(action)) {
                Long newShipperId = null;
                if (isShipperRole) {
                    newShipperId = ownShipper.getId();
                } else {
                    String shipperIdStr = request.getParameter("shipperId");
                    try {
                        if (shipperIdStr != null && !shipperIdStr.trim().isEmpty()) {
                            newShipperId = Long.parseLong(shipperIdStr.trim());
                        }
                    } catch (Exception ignored) {}
                }
                String deliveryTime = request.getParameter("deliveryTime");
                String notes = request.getParameter("notes");
                success = shipperDeliveryDAO.scheduleRetryDelivery(orderId, newShipperId, deliveryTime, notes);
                message = success ? "Lên lịch hẹn giao lại thành công!" : "Không thể lên lịch giao lại!";

            } else if ("returnToStock".equalsIgnoreCase(action)) {
                String notes = request.getParameter("notes");
                success = shipperDeliveryDAO.markReturnedToStock(orderId, notes);
                message = success ? "Chuyển hoàn kho và hoàn trả tồn kho hoa quả thành công!" : "Không thể hoàn kho (đơn có thể đã giao thành công hoặc đã hoàn trước đó)!";

            } else if ("markDelivered".equalsIgnoreCase(action)) {
                String notes = request.getParameter("notes");
                success = shipperDeliveryDAO.markDeliveredSuccessfully(orderId, notes);
                message = success ? "Xác nhận giao hàng thành công!" : "Lỗi khi cập nhật trạng thái!";

            } else if ("updateReason".equalsIgnoreCase(action)) {
                String reason = request.getParameter("reason");
                String notes = request.getParameter("notes");
                int attempts = 1;
                try {
                    String aStr = request.getParameter("attempts");
                    if (aStr != null && !aStr.trim().isEmpty()) attempts = Integer.parseInt(aStr.trim());
                } catch (Exception ignored) {}
                success = shipperDeliveryDAO.updateFailureReasonAndNotes(orderId, reason, notes, attempts);
                message = success ? "Cập nhật lý do và ghi chú shipper thành công!" : "Lỗi khi cập nhật!";
            }

            if (isAjax) {
                writeJson(response, success, message);
            } else {
                response.sendRedirect(request.getContextPath() + baseActionPath + "?msg=" + (success ? "success" : "failed"));
            }
        } catch (Exception e) {
            e.printStackTrace();
            if (isAjax) {
                writeJson(response, false, "Lỗi hệ thống: " + e.getMessage());
            } else {
                response.sendRedirect(request.getContextPath() + baseActionPath + "?error=server_error");
            }
        }
    }
}
