package vn.edu.eaut.fruitables.controller.admin;

import vn.edu.eaut.fruitables.dao.IChatDAO;
import vn.edu.eaut.fruitables.dao.IClaimDAO;
import vn.edu.eaut.fruitables.dao.ICouponDAO;
import vn.edu.eaut.fruitables.dao.INotificationDAO;
import vn.edu.eaut.fruitables.dao.impl.ChatDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.ClaimDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.CouponDAOImpl;
import vn.edu.eaut.fruitables.dao.impl.NotificationDAOImpl;
import vn.edu.eaut.fruitables.model.entity.CouponModel;
import vn.edu.eaut.fruitables.model.entity.OrderClaimModel;
import vn.edu.eaut.fruitables.model.entity.UserModel;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.sql.Timestamp;
import java.util.List;
import java.util.UUID;

@WebServlet(urlPatterns = {"/admin/claims"})
public class AdminClaimManageServlet extends HttpServlet {

    private final IClaimDAO claimDAO = new ClaimDAOImpl();
    private final INotificationDAO notificationDAO = new NotificationDAOImpl();
    private final IChatDAO chatDAO = new ChatDAOImpl();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        List<OrderClaimModel> claims = claimDAO.findAll();
        request.setAttribute("claims", claims);
        request.getRequestDispatcher("/WEB-INF/views/admin/claim-list.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");

        try {
            Long claimId = Long.parseLong(request.getParameter("claimId"));
            String action = request.getParameter("action"); // APPROVE, REJECT
            String adminNote = request.getParameter("adminNote");

            OrderClaimModel claim = claimDAO.findById(claimId);
            if (claim == null) {
                response.sendRedirect(request.getContextPath() + "/admin/claims?error=not_found");
                return;
            }

            HttpSession session = request.getSession(false);
            UserModel currentAdmin = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;
            Long adminId = (currentAdmin != null && currentAdmin.getId() != null) ? currentAdmin.getId() : 1L;

            String status = "PENDING";
            String voucherCode = null;
            String orderCode = (claim.getOrderCode() != null && !claim.getOrderCode().isEmpty())
                    ? claim.getOrderCode() : ("ORDER-" + claim.getOrderId());
            String productName = (claim.getProductName() != null && !claim.getProductName().isEmpty())
                    ? claim.getProductName() : "Sản phẩm hoa quả";
            String claimReason = (claim.getReason() != null && !claim.getReason().isEmpty())
                    ? claim.getReason() : "Yêu cầu hoàn trả từ khách hàng";
            String customerName = (claim.getCustomerName() != null && !claim.getCustomerName().isEmpty())
                    ? claim.getCustomerName() : "Quý khách";

            if ("APPROVE".equalsIgnoreCase(action)) {
                status = "APPROVED";
                if ("REFUND_VOUCHER".equalsIgnoreCase(claim.getClaimSolution())) {
                    voucherCode = "CARE-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase();
                    try {
                        ICouponDAO couponDAO = new CouponDAOImpl();
                        CouponModel compCoupon = new CouponModel();
                        compCoupon.setCode(voucherCode);
                        compCoupon.setDiscountType("PERCENT");
                        compCoupon.setDiscountValue(100.0);
                        compCoupon.setTargetAudience("ALL");
                        compCoupon.setMinOrderValue(0.0);
                        compCoupon.setProductId(null);
                        compCoupon.setStartDate(new Timestamp(System.currentTimeMillis()));
                        // Hạn dùng 30 ngày
                        compCoupon.setEndDate(new Timestamp(System.currentTimeMillis() + 30L * 24 * 3600 * 1000));
                        compCoupon.setUsageLimit(1);
                        compCoupon.setStatus(true);
                        couponDAO.save(compCoupon);
                    } catch (Exception e) {
                        e.printStackTrace();
                    }
                }
                if (adminNote == null || adminNote.trim().isEmpty()) {
                    adminNote = "Fruitables chân thành xin lỗi về sự cố với sản phẩm " + productName + ". Chúng tôi đã phê duyệt phương án " +
                            ("REFUND_VOUCHER".equalsIgnoreCase(claim.getClaimSolution())
                                    ? ("bồi thường mã Voucher 100% (" + voucherCode + ").")
                                    : "đổi trả phần quả mới hỏa tốc miễn phí gửi đến bạn.");
                }
            } else if ("REJECT".equalsIgnoreCase(action)) {
                status = "REJECTED";
                if (adminNote == null || adminNote.trim().isEmpty()) {
                    adminNote = "Yêu cầu hoàn trả/bồi thường chưa được phê duyệt do thông tin hoặc hình ảnh minh chứng chưa đáp ứng điều kiện bảo hành 1 đổi 1 của cửa hàng.";
                }
            }

            claimDAO.updateClaimStatus(claimId, status, adminNote, voucherCode);

            // GỬI TIN NHẮN TỰ ĐỘNG TỪ CHĂM SÓC KHÁCH HÀNG (LIVE CHAT) & NOTIFICATION CHO DÙ XÉT DUYỆT THÀNH CÔNG HAY KHÔNG THÀNH CÔNG
            if (claim.getUserId() != null && claim.getUserId() > 0) {
                try {
                    StringBuilder autoDecisionChat = new StringBuilder();
                    if ("APPROVED".equals(status)) {
                        autoDecisionChat.append("✅ [CSKH Fruitables - Thông báo Xét duyệt Hoàn trả / Đền bù THÀNH CÔNG]\n");
                        autoDecisionChat.append("Xin chào ").append(customerName).append(", yêu cầu hoàn trả/bảo hành của bạn cho đơn hàng #").append(orderCode).append(" đã được PHÊ DUYỆT:\n");
                        autoDecisionChat.append("• Sản phẩm: ").append(productName).append("\n");
                        autoDecisionChat.append("• Lý do khiếu nại: ").append(claimReason).append("\n");
                        if (voucherCode != null) {
                            autoDecisionChat.append("• Phương án đền bù: Tặng mã Voucher giảm 100% [ ").append(voucherCode).append(" ] (Hạn sử dụng 30 ngày)\n");
                        } else {
                            autoDecisionChat.append("• Phương án đền bù: Đổi mới sản phẩm hoa quả tươi giao hỏa tốc tận nơi\n");
                        }
                        autoDecisionChat.append("• Tin nhắn từ CSKH: ").append(adminNote).append("\n");
                        autoDecisionChat.append("Fruitables rất mong bạn thông cảm và cảm ơn bạn đã luôn đồng hành cùng cửa hàng. Nếu cần hỗ trợ thêm, bạn hãy phản hồi ngay tại khung chat này nhé!");
                    } else {
                        autoDecisionChat.append("ℹ️ [CSKH Fruitables - Thông báo Kết quả Xét duyệt Yêu cầu Hoàn trả]\n");
                        autoDecisionChat.append("Xin chào ").append(customerName).append(", Bộ phận Chăm sóc Khách hàng Fruitables đã kiểm tra yêu cầu hoàn trả của bạn cho đơn hàng #").append(orderCode).append(":\n");
                        autoDecisionChat.append("• Sản phẩm: ").append(productName).append("\n");
                        autoDecisionChat.append("• Lý do bạn gửi: ").append(claimReason).append("\n");
                        autoDecisionChat.append("• Kết quả xét duyệt: Yêu cầu chưa được phê duyệt\n");
                        autoDecisionChat.append("• Phản hồi chi tiết từ CSKH: ").append(adminNote).append("\n");
                        autoDecisionChat.append("Nếu bạn có thêm hình ảnh/video đối chiếu hoặc cần trao đổi trực tiếp với nhân viên CSKH, bạn vui lòng nhắn tin phản hồi ngay tại đây để chúng tôi hỗ trợ kiểm tra lại nhé!");
                    }

                    chatDAO.sendMessage(claim.getUserId(), "ADMIN", adminId, autoDecisionChat.toString());
                } catch (Exception chatEx) {
                    System.err.println("[AdminClaimManageServlet] Lỗi gửi tin nhắn CSKH tự động: " + chatEx.getMessage());
                }

                try {
                    String title = "APPROVED".equals(status)
                            ? ("Đã duyệt hoàn trả/đền bù đơn #" + orderCode)
                            : ("Kết quả xét duyệt yêu cầu hoàn trả đơn #" + orderCode);
                    notificationDAO.createNotification(
                            claim.getUserId(),
                            claim.getOrderId(),
                            orderCode,
                            title,
                            adminNote + " (Chi tiết đã được gửi vào hộp thoại Chat CSKH)",
                            "ORDER_CLAIM"
                    );
                } catch (Exception ignored) {}
            }

            response.sendRedirect(request.getContextPath() + "/admin/claims?msg=updated");
        } catch (Exception e) {
            e.printStackTrace();
            response.sendRedirect(request.getContextPath() + "/admin/claims?error=exception");
        }
    }
}
