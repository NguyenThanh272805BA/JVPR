package vn.edu.eaut.fruitables.controller.admin;

import vn.edu.eaut.fruitables.dao.INotificationDAO;
import vn.edu.eaut.fruitables.dao.IOrderDAO;
import vn.edu.eaut.fruitables.dao.IShipperDAO;
import vn.edu.eaut.fruitables.dao.impl.NotificationDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.OrderDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.ShipperDAOImpl;
import vn.edu.eaut.fruitables.model.entity.OrderModel;
import vn.edu.eaut.fruitables.model.entity.ShipperModel;
import vn.edu.eaut.fruitables.service.IOrderService;
import vn.edu.eaut.fruitables.service.impl.OrderServiceImpl;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.*;
import java.util.concurrent.ThreadLocalRandom;

@WebServlet(urlPatterns = {"/admin/orders"})
public class OrderManageServlet extends HttpServlet {

    private final IOrderService orderService;
    private final IOrderDAO orderDAO;
    private final IShipperDAO shipperDAO;
    private final INotificationDAO notificationDAO;

    public OrderManageServlet() {
        this.orderService = new OrderServiceImpl();
        this.orderDAO = new OrderDAOImpl();
        this.shipperDAO = new ShipperDAOImpl();
        this.notificationDAO = new NotificationDAOImpl();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String action = request.getParameter("action");

        // AJAX: Lấy chi tiết đơn hàng (Sản phẩm, người nhận, shipper, giá tiền)
        if ("getDetail".equals(action)) {
            response.setContentType("application/json; charset=UTF-8");
            response.setCharacterEncoding("UTF-8");
            try {
                String idParam = request.getParameter("orderId");
                if (idParam != null && !idParam.trim().isEmpty()) {
                    Long orderId = Long.parseLong(idParam.trim());
                    OrderModel order = orderService.findById(orderId);
                    if (order != null) {
                        com.google.gson.Gson gson = new com.google.gson.GsonBuilder()
                                .setDateFormat("dd/MM/yyyy HH:mm:ss")
                                .create();
                        response.getWriter().write(gson.toJson(order));
                        return;
                    }
                }
                response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                response.getWriter().write("{\"error\":\"Không tìm thấy đơn hàng\"}");
            } catch (Exception e) {
                response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                response.getWriter().write("{\"error\":\"" + e.getMessage() + "\"}");
            }
            return;
        }

        String keyword = request.getParameter("keyword");
        String status = request.getParameter("status");
        if (status == null || status.trim().isEmpty()) {
            status = "ALL";
        } else {
            status = status.trim().toUpperCase();
        }
        String startDate = request.getParameter("startDate");
        String endDate = request.getParameter("endDate");

        int page = 1;
        String pageStr = request.getParameter("page");
        if (pageStr != null) {
            try {
                page = Integer.parseInt(pageStr.trim());
                if (page < 1) page = 1;
            } catch (NumberFormatException ignored) {}
        }
        final int pageSize = 25;

        // Lấy toàn bộ đơn theo keyword + ngày để tính chính xác số lượng trên mọi tab trạng thái
        List<OrderModel> allMatchingDateKeyword = orderService.searchAndFilterOrders(keyword, "ALL", startDate, endDate);
        List<ShipperModel> shippers = shipperDAO.findAll();

        int countAllOrders = allMatchingDateKeyword != null ? allMatchingDateKeyword.size() : 0;
        int countPendingAll = 0;
        int countPendingPaid = 0;
        int countPendingHanoi = 0;
        int countPendingProvince = 0;
        int countPendingSafeCod = 0;
        int countPendingHighValue = 0;

        int countConfirmedAll = 0;
        int countPackingAll = 0;
        int countReadyDispatchAll = 0;
        int countReadyDispatchHanoi = 0;
        int countReadyDispatchProvince = 0;

        int countShippingAll = 0;
        int countDeliveredAll = 0;
        int countCompletedAll = 0;
        int countFailedAll = 0;
        int countReturnedAll = 0;
        int countCancelledAll = 0;

        List<OrderModel> statusFilteredOrders = new ArrayList<>();

        if (allMatchingDateKeyword != null) {
            for (OrderModel o : allMatchingDateKeyword) {
                String st = o.getStatus() != null ? o.getStatus().trim().toUpperCase() : "";
                boolean isHanoi = o.isHanoiOrder();
                double total = o.getTotalAmount() != null ? o.getTotalAmount() : 0.0;
                boolean isPaid = "PAID".equalsIgnoreCase(o.getPaymentStatus());

                if ("PENDING".equals(st)) {
                    countPendingAll++;
                    if (isPaid) countPendingPaid++;
                    if (isHanoi) countPendingHanoi++;
                    else countPendingProvince++;
                    if (total < 1000000.0) countPendingSafeCod++;
                    else countPendingHighValue++;
                } else if ("CONFIRMED".equals(st)) {
                    countConfirmedAll++;
                    countReadyDispatchAll++;
                    if (isHanoi) countReadyDispatchHanoi++;
                    else countReadyDispatchProvince++;
                } else if ("PACKING".equals(st)) {
                    countPackingAll++;
                    countReadyDispatchAll++;
                    if (isHanoi) countReadyDispatchHanoi++;
                    else countReadyDispatchProvince++;
                } else if ("SHIPPING".equals(st)) {
                    countShippingAll++;
                } else if ("DELIVERED".equals(st)) {
                    countDeliveredAll++;
                } else if ("COMPLETED".equals(st)) {
                    countCompletedAll++;
                } else if ("FAILED".equals(st)) {
                    countFailedAll++;
                } else if ("RETURNED".equals(st)) {
                    countReturnedAll++;
                } else if ("CANCELLED".equals(st)) {
                    countCancelledAll++;
                }

                boolean matchesTab = "ALL".equals(status)
                        || ("READY_DISPATCH".equals(status) && ("CONFIRMED".equals(st) || "PACKING".equals(st)))
                        || status.equals(st);
                if (matchesTab) {
                    statusFilteredOrders.add(o);
                }
            }
        }

        int totalFilteredOrders = statusFilteredOrders.size();
        int totalPages = Math.max(1, (int) Math.ceil((double) totalFilteredOrders / pageSize));
        if (page > totalPages) page = totalPages;
        int fromIdx = (page - 1) * pageSize;
        int toIdx = Math.min(fromIdx + pageSize, totalFilteredOrders);
        List<OrderModel> pagedOrders = (fromIdx < toIdx)
                ? new ArrayList<>(statusFilteredOrders.subList(fromIdx, toIdx))
                : new ArrayList<>();

        int countTotalNeedAction = countPendingAll + countConfirmedAll + countPackingAll + countShippingAll + countDeliveredAll + countFailedAll;

        request.setAttribute("countAllOrders", countAllOrders);
        request.setAttribute("countPendingAll", countPendingAll);
        request.setAttribute("countPendingPaid", countPendingPaid);
        request.setAttribute("countPendingHanoi", countPendingHanoi);
        request.setAttribute("countPendingProvince", countPendingProvince);
        request.setAttribute("countPendingSafeCod", countPendingSafeCod);
        request.setAttribute("countPendingHighValue", countPendingHighValue);
        request.setAttribute("countConfirmedAll", countConfirmedAll);
        request.setAttribute("countPackingAll", countPackingAll);
        request.setAttribute("countReadyDispatchAll", countReadyDispatchAll);
        request.setAttribute("countReadyDispatchHanoi", countReadyDispatchHanoi);
        request.setAttribute("countReadyDispatchProvince", countReadyDispatchProvince);
        request.setAttribute("countShippingAll", countShippingAll);
        request.setAttribute("countDeliveredAll", countDeliveredAll);
        request.setAttribute("countCompletedAll", countCompletedAll);
        request.setAttribute("countFailedAll", countFailedAll);
        request.setAttribute("countReturnedAll", countReturnedAll);
        request.setAttribute("countCancelledAll", countCancelledAll);
        request.setAttribute("countTotalNeedAction", countTotalNeedAction);

        request.setAttribute("shippers", shippers);
        request.setAttribute("orders", pagedOrders);
        request.setAttribute("totalFilteredOrders", totalFilteredOrders);
        request.setAttribute("currentPage", page);
        request.setAttribute("totalPages", totalPages);
        request.setAttribute("keyword", keyword != null ? keyword : "");
        request.setAttribute("selectedStatus", status);
        request.setAttribute("startDate", startDate != null ? startDate : "");
        request.setAttribute("endDate", endDate != null ? endDate : "");

        request.getRequestDispatcher("/WEB-INF/views/admin/order-list.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        String action = request.getParameter("action");

        boolean isAjax = "XMLHttpRequest".equalsIgnoreCase(request.getHeader("X-Requested-With"))
                || "true".equalsIgnoreCase(request.getParameter("ajax"))
                || (request.getHeader("Accept") != null && request.getHeader("Accept").contains("application/json"));

        // Xử lý Duyệt nhanh & Điều phối tự động theo từng hạng mục hoặc theo danh sách tích chọn
        if ("quickBatchAction".equalsIgnoreCase(action)) {
            response.setContentType("application/json; charset=UTF-8");
            try {
                String batchCategory = request.getParameter("batchCategory");
                String orderIdsCsv = request.getParameter("orderIds");
                String keyword = request.getParameter("keyword");
                String filterStatus = request.getParameter("filterStatus");
                String startDate = request.getParameter("startDate");
                String endDate = request.getParameter("endDate");

                List<OrderModel> targetPool;
                if (orderIdsCsv != null && !orderIdsCsv.trim().isEmpty()) {
                    targetPool = new ArrayList<>();
                    for (String idStr : orderIdsCsv.split(",")) {
                        try {
                            Long oid = Long.parseLong(idStr.trim());
                            OrderModel om = orderDAO.findById(oid);
                            if (om != null) targetPool.add(om);
                        } catch (NumberFormatException ignored) {}
                    }
                } else {
                    targetPool = orderService.searchAndFilterOrders(keyword, filterStatus, startDate, endDate);
                }

                List<ShipperModel> allShippers = shipperDAO.findAll();
                int processedCount = 0;
                int hanoiDispatched = 0;
                int thirdPartyDispatched = 0;
                String actionSummary = "Đã xử lý thành công";

                if (targetPool != null && batchCategory != null) {
                    for (OrderModel o : targetPool) {
                        String st = o.getStatus() != null ? o.getStatus().trim().toUpperCase() : "";
                        boolean isHanoi = o.isHanoiOrder();
                        double total = o.getTotalAmount() != null ? o.getTotalAmount() : 0.0;
                        boolean isPaid = "PAID".equalsIgnoreCase(o.getPaymentStatus());

                        switch (batchCategory.toUpperCase()) {
                            case "APPROVE_ALL_PENDING":
                                if ("PENDING".equals(st)) {
                                    orderService.updateOrderStatus(o.getId(), "CONFIRMED");
                                    processedCount++;
                                }
                                actionSummary = "Đã duyệt tất cả đơn chờ xác nhận";
                                break;

                            case "APPROVE_PAID_PENDING":
                                if ("PENDING".equals(st) && isPaid) {
                                    orderService.updateOrderStatus(o.getId(), "CONFIRMED");
                                    processedCount++;
                                }
                                actionSummary = "Đã duyệt các đơn chờ Đã thanh toán";
                                break;

                            case "APPROVE_HANOI_PENDING":
                                if ("PENDING".equals(st) && isHanoi) {
                                    orderService.updateOrderStatus(o.getId(), "CONFIRMED");
                                    processedCount++;
                                }
                                actionSummary = "Đã duyệt nhanh các đơn khu vực Hà Nội";
                                break;

                            case "APPROVE_PROVINCE_PENDING":
                                if ("PENDING".equals(st) && !isHanoi) {
                                    orderService.updateOrderStatus(o.getId(), "CONFIRMED");
                                    processedCount++;
                                }
                                actionSummary = "Đã duyệt nhanh các đơn Ngoại tỉnh";
                                break;

                            case "APPROVE_SAFE_COD":
                                if ("PENDING".equals(st) && total < 1000000.0) {
                                    orderService.updateOrderStatus(o.getId(), "CONFIRMED");
                                    processedCount++;
                                }
                                actionSummary = "Đã duyệt nhanh các đơn dưới 1.000.000đ";
                                break;

                            case "APPROVE_HIGH_VALUE":
                                if ("PENDING".equals(st) && total >= 1000000.0) {
                                    orderService.updateOrderStatus(o.getId(), "CONFIRMED");
                                    processedCount++;
                                }
                                actionSummary = "Đã duyệt các đơn giá trị cao (>= 1.000.000đ)";
                                break;

                            case "PACK_ALL_CONFIRMED":
                                if ("CONFIRMED".equals(st)) {
                                    orderService.updateOrderStatus(o.getId(), "PACKING");
                                    processedCount++;
                                }
                                actionSummary = "Đã chuyển đóng gói & giữ lạnh toàn bộ đơn đã xác nhận";
                                break;

                            case "AUTO_DISPATCH_ALL":
                                if ("CONFIRMED".equals(st) || "PACKING".equals(st)) {
                                    if (autoDispatchSingleOrder(o, allShippers)) {
                                        processedCount++;
                                        if (isHanoi) hanoiDispatched++;
                                        else thirdPartyDispatched++;
                                    }
                                }
                                actionSummary = "Đã điều phối tự động (Hà Nội -> Shipper hệ thống / Ngoại tỉnh -> ĐVVC thứ 3)";
                                break;

                            case "AUTO_DISPATCH_HANOI":
                                if (("CONFIRMED".equals(st) || "PACKING".equals(st)) && isHanoi) {
                                    if (autoDispatchSingleOrder(o, allShippers)) {
                                        processedCount++;
                                        hanoiDispatched++;
                                    }
                                }
                                actionSummary = "Đã điều phối ngẫu nhiên cho Shipper hệ thống tại Hà Nội";
                                break;

                            case "AUTO_DISPATCH_PROVINCE":
                                if (("CONFIRMED".equals(st) || "PACKING".equals(st)) && !isHanoi) {
                                    if (autoDispatchSingleOrder(o, allShippers)) {
                                        processedCount++;
                                        thirdPartyDispatched++;
                                    }
                                }
                                actionSummary = "Đã điều phối cho các đơn vị vận chuyển bên thứ 3 (Ngoại tỉnh)";
                                break;

                            case "APPROVE_AND_DISPATCH_ALL_PENDING":
                                if ("PENDING".equals(st)) {
                                    orderService.updateOrderStatus(o.getId(), "CONFIRMED");
                                    if (autoDispatchSingleOrder(o, allShippers)) {
                                        processedCount++;
                                        if (isHanoi) hanoiDispatched++;
                                        else thirdPartyDispatched++;
                                    }
                                }
                                actionSummary = "Đã duyệt & tự động điều phối vận chuyển các đơn chờ";
                                break;

                            case "DELIVER_ALL_SHIPPING":
                                if ("SHIPPING".equals(st)) {
                                    orderService.updateOrderStatus(o.getId(), "DELIVERED");
                                    processedCount++;
                                }
                                actionSummary = "Đã xác nhận giao thành công cho các đơn Đang giao";
                                break;

                            case "COMPLETE_ALL_DELIVERED":
                                if ("DELIVERED".equals(st)) {
                                    orderService.updateOrderStatus(o.getId(), "COMPLETED");
                                    processedCount++;
                                }
                                actionSummary = "Đã chốt Hoàn tất & cộng điểm thưởng cho các đơn Đã giao";
                                break;

                            case "RETURN_ALL_FAILED":
                                if ("FAILED".equals(st)) {
                                    orderService.updateOrderStatus(o.getId(), "RETURNED");
                                    processedCount++;
                                }
                                actionSummary = "Đã hoàn kho cho các đơn Giao thất bại";
                                break;

                            case "SELECTED_APPROVE":
                                if ("PENDING".equals(st)) {
                                    orderService.updateOrderStatus(o.getId(), "CONFIRMED");
                                    processedCount++;
                                }
                                actionSummary = "Đã duyệt các đơn được chọn";
                                break;

                            case "SELECTED_PACK":
                                if ("PENDING".equals(st) || "CONFIRMED".equals(st)) {
                                    orderService.updateOrderStatus(o.getId(), "PACKING");
                                    processedCount++;
                                }
                                actionSummary = "Đã chuyển đóng gói các đơn được chọn";
                                break;

                            case "SELECTED_AUTO_DISPATCH":
                                if ("PENDING".equals(st) || "CONFIRMED".equals(st) || "PACKING".equals(st)) {
                                    if ("PENDING".equals(st)) {
                                        orderService.updateOrderStatus(o.getId(), "CONFIRMED");
                                    }
                                    if (autoDispatchSingleOrder(o, allShippers)) {
                                        processedCount++;
                                        if (isHanoi) hanoiDispatched++;
                                        else thirdPartyDispatched++;
                                    }
                                }
                                actionSummary = "Đã điều phối tự động các đơn được chọn";
                                break;

                            case "SELECTED_COMPLETE":
                                if ("SHIPPING".equals(st) || "DELIVERED".equals(st)) {
                                    orderService.updateOrderStatus(o.getId(), "COMPLETED");
                                    processedCount++;
                                }
                                actionSummary = "Đã hoàn tất các đơn được chọn";
                                break;
                        }
                    }
                }

                String detailMsg = actionSummary + ": " + processedCount + " đơn hàng";
                if (hanoiDispatched > 0 || thirdPartyDispatched > 0) {
                    detailMsg += " (Nội bộ Hà Nội: " + hanoiDispatched + " đơn, ĐVVC thứ 3: " + thirdPartyDispatched + " đơn)";
                }

                if (isAjax) {
                    response.getWriter().write(String.format(
                            "{\"success\":true,\"processedCount\":%d,\"hanoiDispatched\":%d,\"thirdPartyDispatched\":%d,\"message\":\"%s\"}",
                            processedCount, hanoiDispatched, thirdPartyDispatched, escapeJson(detailMsg)
                    ));
                    return;
                }
            } catch (Exception e) {
                e.printStackTrace();
                if (isAjax) {
                    response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
                    response.getWriter().write("{\"success\":false,\"message\":\"Lỗi xử lý hàng loạt: " + escapeJson(e.getMessage()) + "\"}");
                    return;
                }
            }
        }

        // Cập nhật trạng thái đơn hàng từ Admin/Shipper
        if ("updateStatus".equals(action)) {
            try {
                Long orderId = Long.parseLong(request.getParameter("orderId"));
                String newStatus = request.getParameter("status"); // CONFIRMED, PACKING, SHIPPING, DELIVERED, COMPLETED, FAILED
                String cancelReason = request.getParameter("cancelReason");

                if (newStatus != null && !newStatus.trim().isEmpty()) {
                    if ("CANCELLED".equalsIgnoreCase(newStatus) && (cancelReason == null || cancelReason.trim().isEmpty())) {
                        cancelReason = "Quản trị viên hủy đơn";
                    }
                    orderService.updateOrderStatus(orderId, newStatus, cancelReason);
                    if (isAjax) {
                        response.setContentType("application/json; charset=UTF-8");
                        response.getWriter().write("{\"success\":true,\"orderId\":" + orderId + ",\"status\":\"" + newStatus + "\"}");
                        return;
                    }
                }
            } catch (Exception e) {
                e.printStackTrace();
                if (isAjax) {
                    response.setContentType("application/json; charset=UTF-8");
                    response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
                    response.getWriter().write("{\"success\":false,\"message\":\"" + escapeJson(e.getMessage()) + "\"}");
                    return;
                }
            }
        }

        // Cập nhật trạng thái thanh toán từ Admin (PAID, UNPAID, REFUNDED)
        if ("updatePaymentStatus".equals(action)) {
            try {
                Long orderId = Long.parseLong(request.getParameter("orderId"));
                String paymentStatus = request.getParameter("paymentStatus");

                if (paymentStatus != null && !paymentStatus.trim().isEmpty()) {
                    orderService.updatePaymentStatus(orderId, paymentStatus);
                    if (isAjax) {
                        response.setContentType("application/json; charset=UTF-8");
                        response.getWriter().write("{\"success\":true,\"orderId\":" + orderId + ",\"paymentStatus\":\"" + escapeJson(paymentStatus) + "\"}");
                        return;
                    }
                }
            } catch (Exception e) {
                e.printStackTrace();
                if (isAjax) {
                    response.setContentType("application/json; charset=UTF-8");
                    response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
                    response.getWriter().write("{\"success\":false,\"message\":\"" + escapeJson(e.getMessage()) + "\"}");
                    return;
                }
            }
        }

        // Nếu submit form thông thường, chuyển hướng bảo toàn bộ lọc và vị trí đơn hàng
        String keyword = request.getParameter("keyword");
        String status = request.getParameter("filterStatus");
        String startDate = request.getParameter("startDate");
        String endDate = request.getParameter("endDate");
        String orderId = request.getParameter("orderId");

        StringBuilder redirectUrl = new StringBuilder(request.getContextPath() + "/admin/orders?");
        if (keyword != null && !keyword.trim().isEmpty()) redirectUrl.append("keyword=").append(java.net.URLEncoder.encode(keyword, "UTF-8")).append("&");
        if (status != null && !status.trim().isEmpty()) redirectUrl.append("status=").append(java.net.URLEncoder.encode(status, "UTF-8")).append("&");
        if (startDate != null && !startDate.trim().isEmpty()) redirectUrl.append("startDate=").append(startDate).append("&");
        if (endDate != null && !endDate.trim().isEmpty()) redirectUrl.append("endDate=").append(endDate).append("&");

        if (orderId != null) {
            redirectUrl.append("#order-row-").append(orderId);
        }

        response.sendRedirect(redirectUrl.toString());
    }

    /**
     * Điều phối tự động 1 đơn hàng:
     * - Nếu trong Hà Nội: gán ngẫu nhiên cho 1 shipper trong hệ thống.
     * - Nếu ngoài Hà Nội: gán cho đơn vị vận chuyển bên thứ 3 (GHTK / GHN / Viettel Post / J&T Express).
     */
    private boolean autoDispatchSingleOrder(OrderModel order, List<ShipperModel> allShippers) {
        if (order == null) return false;

        if (order.isHanoiOrder() && allShippers != null && !allShippers.isEmpty()) {
            ShipperModel randomShipper = allShippers.get(ThreadLocalRandom.current().nextInt(allShippers.size()));
            String trackingNumber = "FRUIT-" + (100000 + ThreadLocalRandom.current().nextInt(900000));
            String estimatedTime = "[Nội thành Hà Nội] Giao hỏa tốc 45 - 90 phút";
            boolean ok = orderDAO.assignShipper(order.getId(), randomShipper.getId(), trackingNumber, estimatedTime);
            if (ok && order.getUserId() != null && order.getUserId() > 0) {
                try {
                    notificationDAO.createNotification(
                            order.getUserId(),
                            order.getId(),
                            order.getOrderCode(),
                            "Tài xế đang giao đơn hàng #" + order.getOrderCode(),
                            "Tài xế " + randomShipper.getFullName() + " (" + randomShipper.getPhone() + ") đã nhận đơn hàng tại Hà Nội và đang giao hỏa tốc đến bạn với thùng giữ nhiệt 4°C.",
                            "ORDER_SHIPPING"
                    );
                } catch (Exception ignored) {}
            }
            return ok;
        } else {
            String[] carrier = AdminDispatchServlet.pickThirdPartyCarrier(null);
            String carrierPrefix = carrier[0];
            String carrierName = carrier[1];
            String trackingNumber = carrierPrefix + "-" + (100000 + ThreadLocalRandom.current().nextInt(900000));
            String estimatedTime = "[" + carrierPrefix + " - " + order.getRegionName() + "] Giao tiêu chuẩn 1 - 2 ngày";
            boolean ok = orderDAO.assignThirdPartyCarrier(order.getId(), trackingNumber, estimatedTime);
            if (ok && order.getUserId() != null && order.getUserId() > 0) {
                try {
                    notificationDAO.createNotification(
                            order.getUserId(),
                            order.getId(),
                            order.getOrderCode(),
                            "Đơn hàng #" + order.getOrderCode() + " đã bàn giao ĐVVC liên tỉnh",
                            "Đơn hàng giao tới " + order.getRegionName() + " đã được bàn giao cho " + carrierName + " (Mã vận đơn: " + trackingNumber + "). Dự kiến giao: " + estimatedTime + ".",
                            "ORDER_SHIPPING"
                    );
                } catch (Exception ignored) {}
            }
            return ok;
        }
    }

    private String escapeJson(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"");
    }
}
