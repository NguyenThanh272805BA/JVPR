package vn.edu.eaut.fruitables.controller.admin;

import vn.edu.eaut.fruitables.service.ICouponService;
import vn.edu.eaut.fruitables.service.impl.CouponServiceImpl;
import vn.edu.eaut.fruitables.util.DBConnectionUtil;

import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

@WebServlet(urlPatterns = {"/admin/coupons/toggle-status", "/admin/coupons/hard-delete"})
public class CouponActionServlet extends HttpServlet {

    private final ICouponService couponService = new CouponServiceImpl();

    private boolean isCouponUsedInOrders(int couponId) {
        String sql = "SELECT COUNT(*) FROM orders WHERE coupon_id = ?";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, couponId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getInt(1) > 0;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return false;
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws IOException {
        String path = request.getServletPath();
        String idParam = request.getParameter("id");

        if (idParam == null || idParam.trim().isEmpty()) {
            response.sendRedirect(request.getContextPath() + "/admin/coupons?message=Error");
            return;
        }

        try {
            int id = Integer.parseInt(idParam.trim());

            if ("/admin/coupons/toggle-status".equals(path)) {
                String action = request.getParameter("action");
                if ("hide".equals(action)) {
                    couponService.softDelete(id); // Khóa mềm
                } else if ("restore".equals(action)) {
                    couponService.restore(id); // Khôi phục
                }
                response.sendRedirect(request.getContextPath() + "/admin/coupons?message=Success");
            } else if ("/admin/coupons/hard-delete".equals(path)) {
                if (isCouponUsedInOrders(id)) {
                    response.sendRedirect(request.getContextPath() + "/admin/coupons?message=CannotDeleteUsed");
                    return;
                }
                couponService.hardDelete(id); // Xóa cứng
                response.sendRedirect(request.getContextPath() + "/admin/coupons?message=DeleteSuccess");
            } else {
                response.sendRedirect(request.getContextPath() + "/admin/coupons");
            }
        } catch (Exception e) {
            e.printStackTrace();
            response.sendRedirect(request.getContextPath() + "/admin/coupons?message=Error");
        }
    }
}
