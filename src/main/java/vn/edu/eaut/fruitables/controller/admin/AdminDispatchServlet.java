package vn.edu.eaut.fruitables.controller.admin;

import vn.edu.eaut.fruitables.dao.INotificationDAO;
import vn.edu.eaut.fruitables.dao.IOrderDAO;
import vn.edu.eaut.fruitables.dao.IShipperDAO;
import vn.edu.eaut.fruitables.dao.impl.NotificationDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.OrderDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.ShipperDAOImpl;
import vn.edu.eaut.fruitables.model.entity.OrderModel;
import vn.edu.eaut.fruitables.model.entity.ShipperModel;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.List;
import java.util.concurrent.ThreadLocalRandom;

@WebServlet(urlPatterns = {"/admin/orders/dispatch"})
public class AdminDispatchServlet extends HttpServlet {

    private final IOrderDAO orderDAO = new OrderDAOImpl();
    private final IShipperDAO shipperDAO = new ShipperDAOImpl();
    private final INotificationDAO notificationDAO = new NotificationDAOImpl();

    // Danh sách các đơn vị vận chuyển bên thứ 3 (cho đơn hàng ngoài phạm vi Hà Nội)
    private static final String[][] THIRD_PARTY_CARRIERS = {
            {"GHTK", "ĐVVC thứ 3: Giao Hàng Tiết Kiệm (GHTK)", "1900 6092", "Xe tải lạnh GHTK"},
            {"GHN",  "ĐVVC thứ 3: Giao Hàng Nhanh (GHN)",      "1900 636677", "Xe tải lạnh GHN"},
            {"VTP",  "ĐVVC thứ 3: Viettel Post Cold-Chain",    "1900 8095", "Xe tải lạnh ViettelPost"},
            {"JNT",  "ĐVVC thứ 3: J&T Express Fresh",          "1900 1088", "Xe tải lạnh J&T Express"}
    };

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        List<ShipperModel> shippers = shipperDAO.findAll();
        request.setAttribute("shippers", shippers);
        response.sendRedirect(request.getContextPath() + "/admin/orders");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setContentType("application/json; charset=UTF-8");

        boolean isAjax = "XMLHttpRequest".equalsIgnoreCase(request.getHeader("X-Requested-With"))
                || "true".equalsIgnoreCase(request.getParameter("ajax"));

        try {
            long orderId = Long.parseLong(request.getParameter("orderId"));
            String shipperParam = request.getParameter("shipperId");
            String dispatchMode = request.getParameter("dispatchMode"); // "AUTO" hoặc thủ công
            String estimatedTime = request.getParameter("estimatedTime");

            OrderModel order = orderDAO.findById(orderId);
            if (order == null) {
                if (isAjax) {
                    response.getWriter().write("{\"success\":false,\"message\":\"Đơn hàng không tồn tại!\"}");
                } else {
                    response.sendRedirect(request.getContextPath() + "/admin/orders?error=not_found");
                }
                return;
            }

            boolean isAutoMode = "AUTO".equalsIgnoreCase(dispatchMode)
                    || "AUTO".equalsIgnoreCase(shipperParam)
                    || shipperParam == null || shipperParam.trim().isEmpty();

            boolean useThirdParty = false;
            String selectedCarrierCode = null;
            Long targetShipperId = null;

            if (isAutoMode) {
                // Tự động phân tích địa chỉ đơn hàng: Trong Hà Nội -> Random Shipper hệ thống; Ngoài Hà Nội -> ĐVVC thứ 3
                if (order.isHanoiOrder()) {
                    List<ShipperModel> allShippers = shipperDAO.findAll();
                    if (allShippers != null && !allShippers.isEmpty()) {
                        ShipperModel randomShipper = allShippers.get(ThreadLocalRandom.current().nextInt(allShippers.size()));
                        targetShipperId = randomShipper.getId();
                    } else {
                        useThirdParty = true;
                    }
                } else {
                    useThirdParty = true;
                }
            } else if (shipperParam.toUpperCase().startsWith("3PL:")) {
                useThirdParty = true;
                selectedCarrierCode = shipperParam.substring(4).trim().toUpperCase();
            } else {
                targetShipperId = Long.parseLong(shipperParam.trim());
            }

            if (useThirdParty) {
                String[] carrier = pickThirdPartyCarrier(selectedCarrierCode);
                String carrierPrefix = carrier[0];
                String carrierName = carrier[1];
                String carrierPhone = carrier[2];
                String carrierPlate = carrier[3];

                String trackingNumber = carrierPrefix + "-" + (100000 + ThreadLocalRandom.current().nextInt(900000));
                if (estimatedTime == null || estimatedTime.trim().isEmpty() || estimatedTime.contains("45 - 60 phút")) {
                    estimatedTime = "[" + carrierPrefix + " - " + order.getRegionName() + "] Giao tiêu chuẩn 1 - 2 ngày";
                }

                boolean ok = orderDAO.assignThirdPartyCarrier(orderId, trackingNumber, estimatedTime);
                if (ok) {
                    if (order.getUserId() != null && order.getUserId() > 0) {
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

                    if (isAjax) {
                        response.getWriter().write(String.format(
                                "{\"success\":true,\"isThirdParty\":true,\"region\":\"%s\",\"message\":\"Đã điều phối cho %s (%s)\",\"trackingNumber\":\"%s\",\"shipperName\":\"%s\",\"phone\":\"%s\",\"vehiclePlate\":\"%s\"}",
                                escapeJson(order.getRegionName()), escapeJson(carrierName), trackingNumber,
                                trackingNumber, escapeJson(carrierName), escapeJson(carrierPhone), escapeJson(carrierPlate)
                        ));
                    } else {
                        response.sendRedirect(request.getContextPath() + "/admin/orders?msg=dispatched_3pl");
                    }
                    return;
                }
            } else {
                ShipperModel shipper = shipperDAO.findById(targetShipperId);
                if (shipper == null) {
                    if (isAjax) {
                        response.getWriter().write("{\"success\":false,\"message\":\"Shipper không tồn tại!\"}");
                    } else {
                        response.sendRedirect(request.getContextPath() + "/admin/orders?error=not_found");
                    }
                    return;
                }

                if (estimatedTime == null || estimatedTime.trim().isEmpty()) {
                    estimatedTime = "[Nội thành Hà Nội] Giao hỏa tốc 45 - 90 phút";
                }

                String trackingNumber = "FRUIT-" + (100000 + ThreadLocalRandom.current().nextInt(900000));
                boolean ok = orderDAO.assignShipper(orderId, shipper.getId(), trackingNumber, estimatedTime);
                if (ok) {
                    if (order.getUserId() != null && order.getUserId() > 0) {
                        try {
                            notificationDAO.createNotification(
                                    order.getUserId(),
                                    order.getId(),
                                    order.getOrderCode(),
                                    "Tài xế đang giao đơn hàng #" + order.getOrderCode(),
                                    "Tài xế " + shipper.getFullName() + " (" + shipper.getPhone() + ") đã nhận đơn hàng tại Hà Nội và đang giao hỏa tốc đến bạn với thùng giữ nhiệt 4°C.",
                                    "ORDER_SHIPPING"
                            );
                        } catch (Exception ignored) {}
                    }

                    if (isAjax) {
                        response.getWriter().write(String.format(
                                "{\"success\":true,\"isThirdParty\":false,\"region\":\"Hà Nội\",\"message\":\"Đã điều phối Shipper nội bộ: %s (%s)\",\"trackingNumber\":\"%s\",\"shipperName\":\"%s\",\"phone\":\"%s\",\"vehiclePlate\":\"%s\"}",
                                escapeJson(shipper.getFullName()), trackingNumber,
                                trackingNumber, escapeJson(shipper.getFullName()), escapeJson(shipper.getPhone()), escapeJson(shipper.getVehiclePlate())
                        ));
                    } else {
                        response.sendRedirect(request.getContextPath() + "/admin/orders?msg=dispatched");
                    }
                    return;
                }
            }

            if (isAjax) {
                response.getWriter().write("{\"success\":false,\"message\":\"Không thể cập nhật điều phối đơn hàng!\"}");
            } else {
                response.sendRedirect(request.getContextPath() + "/admin/orders?error=failed");
            }
        } catch (Exception e) {
            e.printStackTrace();
            if (isAjax) {
                response.getWriter().write("{\"success\":false,\"message\":\"Lỗi hệ thống: " + escapeJson(e.getMessage()) + "\"}");
            } else {
                response.sendRedirect(request.getContextPath() + "/admin/orders?error=exception");
            }
        }
    }

    public static String[] pickThirdPartyCarrier(String preferredCode) {
        if (preferredCode != null && !preferredCode.isEmpty()) {
            for (String[] c : THIRD_PARTY_CARRIERS) {
                if (c[0].equalsIgnoreCase(preferredCode)) {
                    return c;
                }
            }
        }
        return THIRD_PARTY_CARRIERS[ThreadLocalRandom.current().nextInt(THIRD_PARTY_CARRIERS.length)];
    }

    private String escapeJson(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"");
    }
}
