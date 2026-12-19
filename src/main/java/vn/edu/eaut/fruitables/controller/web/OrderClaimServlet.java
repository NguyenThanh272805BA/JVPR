package vn.edu.eaut.fruitables.controller.web;

import vn.edu.eaut.fruitables.dao.IChatDAO;
import vn.edu.eaut.fruitables.dao.IClaimDAO;
import vn.edu.eaut.fruitables.dao.INotificationDAO;
import vn.edu.eaut.fruitables.dao.IOrderDAO;
import vn.edu.eaut.fruitables.dao.impl.ChatDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.ClaimDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.NotificationDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.OrderDAOImpl;
import vn.edu.eaut.fruitables.model.entity.OrderDetailModel;
import vn.edu.eaut.fruitables.model.entity.OrderModel;
import vn.edu.eaut.fruitables.model.entity.OrderClaimModel;
import vn.edu.eaut.fruitables.model.entity.UserModel;

import javax.servlet.ServletException;
import javax.servlet.annotation.MultipartConfig;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import javax.servlet.http.Part;
import java.io.File;
import java.io.IOException;
import java.nio.file.Paths;
import java.util.List;
import java.util.Set;

@WebServlet(urlPatterns = {"/order/claim"})
@MultipartConfig(
        fileSizeThreshold = 1024 * 1024 * 2, // 2MB
        maxFileSize = 1024 * 1024 * 10,      // 10MB
        maxRequestSize = 1024 * 1024 * 20    // 20MB
)
public class OrderClaimServlet extends HttpServlet {

    private final IOrderDAO orderDAO = new OrderDAOImpl();
    private final IClaimDAO claimDAO = new ClaimDAOImpl();
    private final IChatDAO chatDAO = new ChatDAOImpl();
    private final INotificationDAO notificationDAO = new NotificationDAOImpl();
    private static final String UPLOAD_DIR = "assets/uploads/claims";

    private boolean isVerifiedGuestOrder(HttpSession session, OrderModel order) {
        if (session == null || order == null || order.getId() == null) return false;
        @SuppressWarnings("unchecked")
        Set<Long> verifiedIds = (Set<Long>) session.getAttribute("VERIFIED_GUEST_ORDER_IDS");
        return verifiedIds != null && verifiedIds.contains(order.getId());
    }

    private boolean canAccessOrder(HttpSession session, UserModel user, OrderModel order) {
        if (order == null) return false;
        if (user != null) {
            boolean isOwner = (order.getUserId() != null && order.getUserId().equals(user.getId()));
            boolean isAdmin = (user.getRoleId() != null && (user.getRoleId() == 1 || user.getRoleId() == 2));
            if (isOwner || isAdmin) return true;
        }
        return isVerifiedGuestOrder(session, order);
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        HttpSession session = request.getSession();
        UserModel user = (UserModel) session.getAttribute("USERMODEL");

        String orderIdStr = request.getParameter("orderId");
        if (orderIdStr == null || orderIdStr.trim().isEmpty()) {
            response.sendRedirect(request.getContextPath() + (user != null ? "/order-history" : "/guest-tracking"));
            return;
        }

        try {
            Long orderId = Long.parseLong(orderIdStr.trim());
            OrderModel order = orderDAO.findById(orderId);
            if (order == null) {
                response.sendRedirect(request.getContextPath() + (user != null ? "/order-history" : "/guest-tracking"));
                return;
            }

            if (!canAccessOrder(session, user, order)) {
                if (user == null) {
                    response.sendRedirect(request.getContextPath() + "/login?message=PleaseLoginToClaim");
                } else {
                    response.sendRedirect(request.getContextPath() + "/order-history?message=AccessDenied");
                }
                return;
            }

            List<OrderDetailModel> details = orderDAO.findOrderDetailsByOrderId(orderId);
            order.setDetails(details);

            List<OrderClaimModel> existingClaims = claimDAO.findByOrderId(orderId);

            request.setAttribute("order", order);
            request.setAttribute("existingClaims", existingClaims);
            request.getRequestDispatcher("/WEB-INF/views/web/order-claim.jsp").forward(request, response);
        } catch (Exception e) {
            e.printStackTrace();
            response.sendRedirect(request.getContextPath() + (user != null ? "/order-history" : "/guest-tracking"));
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession();
        UserModel user = (UserModel) session.getAttribute("USERMODEL");

        try {
            long orderId = Long.parseLong(request.getParameter("orderId"));
            OrderModel order = orderDAO.findById(orderId);

            if (order == null || !canAccessOrder(session, user, order)) {
                if (user == null) {
                    response.sendRedirect(request.getContextPath() + "/login?message=PleaseLoginToClaim");
                } else {
                    response.sendRedirect(request.getContextPath() + "/order-history?message=PermissionDenied");
                }
                return;
            }

            // Chỉ chấp nhận khiếu nại cho đơn đã giao thành công / hoàn tất
            String orderStatus = order.getStatus() != null ? order.getStatus().toUpperCase() : "";
            if (!"DELIVERED".equals(orderStatus) && !"COMPLETED".equals(orderStatus)) {
                session.setAttribute("ORDER_MESSAGE_ERROR", "Chỉ hỗ trợ đổi trả/bảo hành cho đơn hàng đã giao thành công!");
                response.sendRedirect(request.getContextPath() + "/order/claim?orderId=" + orderId);
                return;
            }

            long productId = Long.parseLong(request.getParameter("productId"));
            String reason = request.getParameter("reason");
            String customerNote = request.getParameter("customerNote");
            String claimSolution = request.getParameter("claimSolution");

            // Xác minh sản phẩm thuộc đơn hàng
            String productName = null;
            List<OrderDetailModel> details = orderDAO.findOrderDetailsByOrderId(orderId);
            if (details != null) {
                for (OrderDetailModel d : details) {
                    if (d.getProductId() != null && d.getProductId() == productId) {
                        productName = d.getProductName() != null ? d.getProductName() : "Sản phẩm trong đơn";
                        break;
                    }
                }
            }
            if (productName == null) {
                session.setAttribute("ORDER_MESSAGE_ERROR", "Sản phẩm được chọn không thuộc đơn hàng này!");
                response.sendRedirect(request.getContextPath() + "/order/claim?orderId=" + orderId);
                return;
            }

            // Xử lý upload ảnh bằng chứng
            String proofImageUrl = null;
            try {
                Part filePart = request.getPart("proofImage");
                if (filePart != null && filePart.getSize() > 0) {
                    String fileName = Paths.get(filePart.getSubmittedFileName()).getFileName().toString()
                            .replaceAll("[^a-zA-Z0-9._-]", "_");
                    String appPath = request.getServletContext().getRealPath("");
                    String savePath = appPath + File.separator + UPLOAD_DIR;
                    File uploadDir = new File(savePath);
                    if (!uploadDir.exists()) {
                        uploadDir.mkdirs();
                    }
                    String uniqueFileName = System.currentTimeMillis() + "_" + fileName;
                    filePart.write(savePath + File.separator + uniqueFileName);
                    proofImageUrl = request.getContextPath() + "/" + UPLOAD_DIR + "/" + uniqueFileName;
                }
            } catch (Exception ignored) {}

            if (proofImageUrl == null || proofImageUrl.trim().isEmpty()) {
                proofImageUrl = "https://images.unsplash.com/photo-1546548970-71785318a17b?w=500";
            }

            String finalReason = (reason != null && !reason.trim().isEmpty())
                    ? reason.trim()
                    : "Hoa quả dập nát, hỏng trong quá trình vận chuyển";
            String finalSolution = "REFUND_VOUCHER".equalsIgnoreCase(claimSolution)
                    ? "REFUND_VOUCHER"
                    : "REPLACE_PRODUCT";

            Long claimUserId = (user != null && order.getUserId() != null && order.getUserId().equals(user.getId()))
                    ? user.getId()
                    : order.getUserId();

            OrderClaimModel claim = new OrderClaimModel();
            claim.setOrderId(orderId);
            claim.setUserId(claimUserId);
            claim.setProductId(productId);
            claim.setReason(finalReason);
            claim.setCustomerNote(customerNote);
            claim.setProofImageUrl(proofImageUrl);
            claim.setClaimSolution(finalSolution);
            claim.setStatus("PENDING");

            claimDAO.insertClaim(claim);

            String orderCode = (order.getOrderCode() != null && !order.getOrderCode().isEmpty())
                    ? order.getOrderCode() : ("ORDER-" + orderId);
            String customerName = (order.getRecipientName() != null && !order.getRecipientName().trim().isEmpty())
                    ? order.getRecipientName().trim()
                    : (user != null && user.getFullName() != null ? user.getFullName().trim() : "Quý khách");
            String solutionLabel = "REFUND_VOUCHER".equalsIgnoreCase(finalSolution)
                    ? "Bồi thường mã Voucher 100%"
                    : "Đổi trả sản phẩm hoa quả mới hỏa tốc";

            // Chỉ gửi tin nhắn Live Chat & thông báo khi có userId (tài khoản thành viên)
            if (claimUserId != null && claimUserId > 0) {
                try {
                    StringBuilder autoChatMsg = new StringBuilder();
                    autoChatMsg.append("🌿 [CSKH Fruitables - Xác nhận tiếp nhận yêu cầu hoàn trả/bảo hành]\n");
                    autoChatMsg.append("Xin chào ").append(customerName).append(", Bộ phận Chăm sóc Khách hàng Fruitables đã nhận được yêu cầu hoàn trả của bạn cho đơn hàng #").append(orderCode).append(":\n");
                    autoChatMsg.append("• Sản phẩm: ").append(productName).append("\n");
                    autoChatMsg.append("• Lý do ghi nhận: ").append(finalReason).append("\n");
                    if (customerNote != null && !customerNote.trim().isEmpty()) {
                        autoChatMsg.append("• Ghi chú của bạn: \"").append(customerNote.trim()).append("\"\n");
                    }
                    autoChatMsg.append("• Phương án đề xuất: ").append(solutionLabel).append("\n");
                    autoChatMsg.append("Fruitables chân thành xin lỗi bạn vì sự cố này. Yêu cầu của bạn đang được bộ phận CSKH ưu tiên kiểm tra và sẽ có tin nhắn thông báo kết quả xét duyệt tự động ngay khi hoàn tất (tối đa trong 2 giờ). Bạn có thể trao đổi thêm trực tiếp tại hộp chat này nhé!");

                    chatDAO.sendMessage(claimUserId, "ADMIN", 1L, autoChatMsg.toString());
                } catch (Exception chatEx) {
                    System.err.println("[OrderClaimServlet] Lỗi gửi tin nhắn CSKH tự động: " + chatEx.getMessage());
                }

                try {
                    notificationDAO.createNotification(
                            claimUserId,
                            orderId,
                            orderCode,
                            "CSKH đã tiếp nhận yêu cầu hoàn trả đơn #" + orderCode,
                            "Yêu cầu hoàn trả sản phẩm " + productName + " (Lý do: " + finalReason + ") đã được CSKH tiếp nhận. Kiểm tra mục Chat CSKH để xem chi tiết.",
                            "ORDER_CLAIM"
                    );
                } catch (Exception ignored) {}
            }

            session.setAttribute("ORDER_MESSAGE_SUCCESS", "Yêu cầu hoàn trả của bạn đã được gửi thành công! Bộ phận CSKH sẽ liên hệ xác minh và xử lý sớm nhất.");
            response.sendRedirect(request.getContextPath() + "/order/claim?orderId=" + orderId + "&success=1");
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("ORDER_MESSAGE_ERROR", "Không thể gửi yêu cầu khiếu nại: " + e.getMessage());
            response.sendRedirect(request.getContextPath() + (user != null ? "/order-history" : "/guest-tracking"));
        }
    }
}
