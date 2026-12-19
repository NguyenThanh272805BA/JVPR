package vn.edu.eaut.fruitables.controller.admin;

import vn.edu.eaut.fruitables.model.entity.CouponModel;
import vn.edu.eaut.fruitables.service.ICouponService;
import vn.edu.eaut.fruitables.service.IProductService;
import vn.edu.eaut.fruitables.service.impl.CouponServiceImpl;
import vn.edu.eaut.fruitables.service.impl.ProductServiceImpl;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.sql.Timestamp;

@WebServlet(urlPatterns = {"/admin/coupons/edit"})
public class CouponEditServlet extends HttpServlet {

    private final ICouponService couponService = new CouponServiceImpl();
    private final IProductService productService = new ProductServiceImpl();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        try {
            int id = Integer.parseInt(request.getParameter("id"));
            CouponModel coupon = couponService.findById(id);

            if (coupon == null) {
                response.sendRedirect(request.getContextPath() + "/admin/coupons?message=NotFound");
                return;
            }

            request.setAttribute("coupon", coupon);
            request.setAttribute("products", productService.findAll());
            request.getRequestDispatcher("/WEB-INF/views/admin/coupon-form.jsp").forward(request, response);
        } catch (Exception e) {
            e.printStackTrace();
            response.sendRedirect(request.getContextPath() + "/admin/coupons?message=Error");
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        try {
            int couponId = Integer.parseInt(request.getParameter("id"));
            String normalizedCode = request.getParameter("code").toUpperCase().trim();
            String discountType = request.getParameter("discountType");
            double discountValue = Double.parseDouble(request.getParameter("discountValue"));

            CouponModel coupon = new CouponModel();
            coupon.setId(couponId);
            coupon.setCode(normalizedCode);
            coupon.setDiscountType(discountType);
            coupon.setDiscountValue(discountValue);
            coupon.setMinOrderValue(Double.parseDouble(request.getParameter("minOrderValue")));

            // Thêm trường đối tượng áp dụng
            String targetAudience = request.getParameter("targetAudience");
            coupon.setTargetAudience(targetAudience != null ? targetAudience : "ALL");

            // Thêm trường sản phẩm áp dụng riêng
            String productIdStr = request.getParameter("productId");
            if (productIdStr != null && !productIdStr.trim().isEmpty() && !productIdStr.equals("all")) {
                try {
                    coupon.setProductId(Long.parseLong(productIdStr.trim()));
                } catch (NumberFormatException ignored) {}
            }

            String startDateStr = request.getParameter("startDate").replace("T", " ");
            String endDateStr = request.getParameter("endDate").replace("T", " ");
            if (startDateStr.length() == 16) startDateStr += ":00";
            if (endDateStr.length() == 16) endDateStr += ":00";

            Timestamp startTs = Timestamp.valueOf(startDateStr);
            Timestamp endTs = Timestamp.valueOf(endDateStr);
            if (normalizedCode.isEmpty() || !endTs.after(startTs) || discountValue <= 0
                    || ("PERCENT".equalsIgnoreCase(discountType) && discountValue > 100)) {
                response.sendRedirect(request.getContextPath() + "/admin/coupons?message=InvalidData");
                return;
            }
            CouponModel existingByCode = couponService.findByCode(normalizedCode);
            if (existingByCode != null && !existingByCode.getId().equals(couponId)) {
                response.sendRedirect(request.getContextPath() + "/admin/coupons?message=DuplicateCode");
                return;
            }

            coupon.setStartDate(startTs);
            coupon.setEndDate(endTs);

            coupon.setUsageLimit(Integer.parseInt(request.getParameter("usageLimit")));
            coupon.setStatus(request.getParameter("status") != null);

            couponService.update(coupon);
            response.sendRedirect(request.getContextPath() + "/admin/coupons?message=Success");
        } catch (Exception e) {
            e.printStackTrace();
            response.sendRedirect(request.getContextPath() + "/admin/coupons?message=Error");
        }
    }
}