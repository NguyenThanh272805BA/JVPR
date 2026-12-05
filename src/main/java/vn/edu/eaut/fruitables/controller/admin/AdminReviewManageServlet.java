package vn.edu.eaut.fruitables.controller.admin;

import com.google.gson.Gson;
import vn.edu.eaut.fruitables.dao.IReviewDAO;
import vn.edu.eaut.fruitables.dao.impl.ReviewDAOImpl;
import vn.edu.eaut.fruitables.model.dto.ProductReviewSummaryDTO;
import vn.edu.eaut.fruitables.model.dto.ReviewAnalysisDTO;
import vn.edu.eaut.fruitables.model.entity.ReviewModel;
import vn.edu.eaut.fruitables.model.entity.UserModel;
import vn.edu.eaut.fruitables.service.IGeminiService;
import vn.edu.eaut.fruitables.service.impl.GeminiServiceImpl;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/admin/reviews"})
public class AdminReviewManageServlet extends HttpServlet {

    private final IReviewDAO reviewDAO = new ReviewDAOImpl();
    private final IGeminiService geminiService = new GeminiServiceImpl();
    private final Gson gson = new Gson();
    private static final int PAGE_SIZE = 15;

    private String cleanParam(String val, String defaultVal) {
        return (val == null || val.trim().isEmpty()) ? defaultVal : val.trim();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        UserModel currentUser = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;
        if (currentUser == null || currentUser.getRoleId() == null
                || (currentUser.getRoleId() != 1 && currentUser.getRoleId() != 2)) {
            response.sendRedirect(request.getContextPath() + "/login");
            return;
        }

        String sentiment = cleanParam(request.getParameter("sentiment"), "ALL").toUpperCase();
        String keyword = cleanParam(request.getParameter("keyword"), "");
        String ratingFilter = cleanParam(request.getParameter("rating"), "ALL").toUpperCase();
        String replyStatus = cleanParam(request.getParameter("replyStatus"), "ALL").toUpperCase();
        String sortBy = cleanParam(request.getParameter("sort"), "newest");

        Long selectedProductId = null;
        String productIdStr = request.getParameter("productId");
        if (productIdStr != null && !productIdStr.trim().isEmpty() && !"ALL".equalsIgnoreCase(productIdStr.trim())) {
            try {
                selectedProductId = Long.parseLong(productIdStr.trim());
            } catch (NumberFormatException ignored) {}
        }

        int page = 1;
        String pageStr = request.getParameter("page");
        if (pageStr != null) {
            try {
                page = Integer.parseInt(pageStr);
                if (page < 1) page = 1;
            } catch (NumberFormatException ignored) {}
        }

        List<ReviewModel> reviews = reviewDAO.findAllReviews(sentiment, keyword, selectedProductId, ratingFilter, replyStatus, sortBy, page, PAGE_SIZE);
        int totalReviews = reviewDAO.countReviews(sentiment, keyword, selectedProductId, ratingFilter, replyStatus);
        int totalPages = (int) Math.ceil((double) totalReviews / PAGE_SIZE);
        if (totalPages == 0) totalPages = 1;
        if (page > totalPages) {
            page = totalPages;
            reviews = reviewDAO.findAllReviews(sentiment, keyword, selectedProductId, ratingFilter, replyStatus, sortBy, page, PAGE_SIZE);
        }

        // Thống kê nhanh cho các tab badge toàn hệ thống
        int countPositive = reviewDAO.countReviews("POSITIVE", null);
        int countNegative = reviewDAO.countReviews("NEGATIVE", null);
        int countNeutral = reviewDAO.countReviews("NEUTRAL", null);
        int countAll = reviewDAO.countReviews("ALL", null);
        int countUnreplied = reviewDAO.countUnrepliedReviews();

        // Tổng hợp & Phân tích đánh giá theo từng sản phẩm (Số sao, Bình luận, Cảm xúc, Khiếu nại)
        List<ProductReviewSummaryDTO> productSummaries = reviewDAO.getProductReviewSummaries();
        int totalAnalyzedProducts = productSummaries != null ? productSummaries.size() : 0;
        int criticalProductsCount = 0;
        int excellentProductsCount = 0;
        double weightedRatingSum = 0.0;
        int weightedReviewCount = 0;
        String selectedProductName = null;

        if (productSummaries != null) {
            for (ProductReviewSummaryDTO ps : productSummaries) {
                if ("CRITICAL_CHECK".equals(ps.getQualityStatus()) || "WARNING".equals(ps.getQualityStatus())) {
                    criticalProductsCount++;
                } else if ("EXCELLENT".equals(ps.getQualityStatus())) {
                    excellentProductsCount++;
                }
                weightedRatingSum += ps.getAvgRating() * ps.getTotalReviews();
                weightedReviewCount += ps.getTotalReviews();

                if (selectedProductId != null && selectedProductId.equals(ps.getProductId())) {
                    selectedProductName = ps.getProductName();
                }
            }
        }
        double overallAvgRating = weightedRatingSum > 0 && weightedReviewCount > 0
                ? Math.round((weightedRatingSum / weightedReviewCount) * 10.0) / 10.0
                : 5.0;

        request.setAttribute("reviews", reviews);
        request.setAttribute("totalReviews", totalReviews);
        request.setAttribute("totalPages", totalPages);
        request.setAttribute("currentPage", page);
        request.setAttribute("selectedSentiment", sentiment);
        request.setAttribute("keyword", keyword);
        request.setAttribute("selectedProductId", selectedProductId);
        request.setAttribute("selectedProductName", selectedProductName);
        request.setAttribute("selectedRating", ratingFilter);
        request.setAttribute("selectedReplyStatus", replyStatus);
        request.setAttribute("selectedSort", sortBy);

        request.setAttribute("countAll", countAll);
        request.setAttribute("countPositive", countPositive);
        request.setAttribute("countNegative", countNegative);
        request.setAttribute("countNeutral", countNeutral);
        request.setAttribute("countUnreplied", countUnreplied);

        request.setAttribute("productSummaries", productSummaries);
        request.setAttribute("totalAnalyzedProducts", totalAnalyzedProducts);
        request.setAttribute("criticalProductsCount", criticalProductsCount);
        request.setAttribute("excellentProductsCount", excellentProductsCount);
        request.setAttribute("overallAvgRating", overallAvgRating);

        request.getRequestDispatcher("/WEB-INF/views/admin/review-list.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);
        UserModel currentUser = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;
        boolean isAjax = "XMLHttpRequest".equalsIgnoreCase(request.getHeader("X-Requested-With"));

        if (currentUser == null || currentUser.getRoleId() == null
                || (currentUser.getRoleId() != 1 && currentUser.getRoleId() != 2)) {
            if (isAjax) {
                response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
                response.setContentType("application/json; charset=UTF-8");
                response.getWriter().write("{\"success\":false,\"message\":\"Phiên đăng nhập đã hết hạn.\"}");
            } else {
                response.sendRedirect(request.getContextPath() + "/login");
            }
            return;
        }

        String action = request.getParameter("action");
        String reviewIdStr = request.getParameter("reviewId");
        boolean success = false;
        String message = "Không thể xử lý yêu cầu.";

        if (reviewIdStr != null && !reviewIdStr.trim().isEmpty()) {
            try {
                Long reviewId = Long.parseLong(reviewIdStr);

                if ("update_reply".equalsIgnoreCase(action)) {
                    String replyContent = request.getParameter("replyContent");
                    if (replyContent != null && !replyContent.trim().isEmpty()) {
                        String adminName = (currentUser.getFullName() != null && !currentUser.getFullName().trim().isEmpty())
                                ? currentUser.getFullName() : currentUser.getUsername();
                        success = reviewDAO.updateAdminReply(reviewId, replyContent.trim(), adminName);
                        message = success ? "Đã lưu phản hồi của cửa hàng thành công!" : "Không thể cập nhật phản hồi.";
                    } else {
                        message = "Nội dung phản hồi không được để trống.";
                    }
                } else if ("regenerate_ai".equalsIgnoreCase(action)) {
                    ReviewModel rv = reviewDAO.findById(reviewId);
                    if (rv != null) {
                        ReviewAnalysisDTO analysis = geminiService.analyzeAndReplyReview(
                                rv.getProductName(),
                                "Trái cây tươi",
                                rv.getRating(),
                                rv.getComment(),
                                rv.getUserName()
                        );
                        if (analysis != null) {
                            success = reviewDAO.updateAIReply(reviewId, analysis.getReply(), "AI_AGENT", analysis.getSentiment(), analysis.isNeedsSupportFollowup());
                            message = success ? "AI đã phân tích và soạn lại phản hồi thành công!" : "Lỗi khi lưu phản hồi AI.";
                        }
                    }
                }
            } catch (Exception e) {
                e.printStackTrace();
                message = "Lỗi hệ thống: " + e.getMessage();
            }
        }

        if (isAjax) {
            response.setContentType("application/json; charset=UTF-8");
            Map<String, Object> res = new HashMap<>();
            res.put("success", success);
            res.put("message", message);
            response.getWriter().write(gson.toJson(res));
            return;
        }

        StringBuilder redirectUrl = new StringBuilder(request.getContextPath()).append("/admin/reviews?");
        String sentiment = cleanParam(request.getParameter("sentiment"), "ALL");
        String keyword = cleanParam(request.getParameter("keyword"), "");
        String productId = cleanParam(request.getParameter("productId"), "");
        String rating = cleanParam(request.getParameter("rating"), "ALL");
        String replyStatus = cleanParam(request.getParameter("replyStatus"), "ALL");
        String sort = cleanParam(request.getParameter("sort"), "newest");
        String page = cleanParam(request.getParameter("page"), "1");

        redirectUrl.append("sentiment=").append(URLEncoder.encode(sentiment, StandardCharsets.UTF_8.name()));
        if (!keyword.isEmpty()) redirectUrl.append("&keyword=").append(URLEncoder.encode(keyword, StandardCharsets.UTF_8.name()));
        if (!productId.isEmpty()) redirectUrl.append("&productId=").append(URLEncoder.encode(productId, StandardCharsets.UTF_8.name()));
        if (!"ALL".equals(rating)) redirectUrl.append("&rating=").append(URLEncoder.encode(rating, StandardCharsets.UTF_8.name()));
        if (!"ALL".equals(replyStatus)) redirectUrl.append("&replyStatus=").append(URLEncoder.encode(replyStatus, StandardCharsets.UTF_8.name()));
        if (!"newest".equals(sort)) redirectUrl.append("&sort=").append(URLEncoder.encode(sort, StandardCharsets.UTF_8.name()));
        if (!"1".equals(page)) redirectUrl.append("&page=").append(URLEncoder.encode(page, StandardCharsets.UTF_8.name()));

        response.sendRedirect(redirectUrl.toString());
    }
}
