package vn.edu.eaut.fruitables.dao.impl;

import vn.edu.eaut.fruitables.dao.IReviewDAO;
import vn.edu.eaut.fruitables.model.dto.ProductReviewSummaryDTO;
import vn.edu.eaut.fruitables.model.entity.ReviewModel;
import vn.edu.eaut.fruitables.util.DBConnectionUtil;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

public class ReviewDAOImpl implements IReviewDAO {

    @Override
    public List<ReviewModel> findByProductId(Long productId) {
        List<ReviewModel> list = new ArrayList<>();
        String sql = "SELECT r.*, u.full_name, u.avatar_url FROM reviews r " +
                     "JOIN users u ON r.user_id = u.id " +
                     "WHERE r.product_id = ? ORDER BY r.created_at DESC";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, productId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    ReviewModel rv = mapReviewFromResultSet(rs);
                    rv.setUserName(rs.getString("full_name"));
                    rv.setAvatarUrl(rs.getString("avatar_url"));
                    list.add(rv);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    @Override
    public Long getValidOrderIdForReview(Long userId, Long productId) {
        // CHỐNG SPAM: Mỗi lần mua thành công 1 sản phẩm trong đơn hàng DELIVERED/COMPLETED chỉ được đánh giá DUY NHẤT 1 LẦN
        String sql = "SELECT o.id FROM orders o JOIN order_details od ON o.id = od.order_id " +
                "WHERE o.user_id = ? AND od.product_id = ? AND UPPER(TRIM(o.status)) IN ('COMPLETED', 'DELIVERED') " +
                "AND NOT EXISTS (" +
                "    SELECT 1 FROM reviews r WHERE r.user_id = ? AND r.product_id = ? AND r.order_id = o.id" +
                ") LIMIT 1";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, userId);
            ps.setLong(2, productId);
            ps.setLong(3, userId);
            ps.setLong(4, productId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) return rs.getLong("id");
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

    @Override
    public boolean hasAlreadyReviewed(Long userId, Long productId) {
        String sql = "SELECT 1 FROM reviews WHERE user_id = ? AND product_id = ? LIMIT 1";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, userId);
            ps.setLong(2, productId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return false;
    }

    @Override
    public boolean hasPurchasedProduct(Long userId, Long productId) {
        String sql = "SELECT 1 FROM orders o JOIN order_details od ON o.id = od.order_id " +
                "WHERE o.user_id = ? AND od.product_id = ? AND UPPER(TRIM(o.status)) NOT IN ('CANCELLED', 'RETURNED', 'FAILED') LIMIT 1";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, userId);
            ps.setLong(2, productId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return false;
    }

    @Override
    public Long insertReview(ReviewModel review) {
        String sql = "INSERT INTO reviews (user_id, product_id, order_id, rating, comment, image_url, sentiment, is_reported) " +
                     "VALUES (?, ?, ?, ?, ?, ?, ?, ?)";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setLong(1, review.getUserId());
            ps.setLong(2, review.getProductId());
            ps.setLong(3, review.getOrderId());
            ps.setInt(4, review.getRating());
            ps.setString(5, review.getComment());
            ps.setString(6, review.getImageUrl());
            ps.setString(7, review.getSentiment() != null ? review.getSentiment() : "NEUTRAL");
            ps.setBoolean(8, review.getIsReported() != null && review.getIsReported());

            int affectedRows = ps.executeUpdate();
            if (affectedRows > 0) {
                try (ResultSet generatedKeys = ps.getGeneratedKeys()) {
                    if (generatedKeys.next()) {
                        long id = generatedKeys.getLong(1);
                        review.setId(id);
                        return id;
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

    @Override
    public boolean updateAIReply(Long reviewId, String reply, String replyBy, String sentiment, boolean isReported) {
        String sql = "UPDATE reviews SET reply = ?, reply_by = ?, reply_at = NOW(), sentiment = ?, is_reported = ? WHERE id = ?";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, reply);
            ps.setString(2, replyBy != null ? replyBy : "AI_AGENT");
            ps.setString(3, sentiment != null ? sentiment : "NEUTRAL");
            ps.setBoolean(4, isReported);
            ps.setLong(5, reviewId);
            return ps.executeUpdate() > 0;
        } catch (Exception e) {
            e.printStackTrace();
        }
        return false;
    }

    @Override
    public boolean updateAdminReply(Long reviewId, String reply, String replyBy) {
        String sql = "UPDATE reviews SET reply = ?, reply_by = ?, reply_at = NOW() WHERE id = ?";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, reply);
            ps.setString(2, replyBy != null ? replyBy : "ADMIN");
            ps.setLong(3, reviewId);
            return ps.executeUpdate() > 0;
        } catch (Exception e) {
            e.printStackTrace();
        }
        return false;
    }

    @Override
    public ReviewModel findById(Long reviewId) {
        String sql = "SELECT r.*, u.full_name, u.avatar_url, p.name AS product_name, p.image_url AS product_image " +
                     "FROM reviews r " +
                     "JOIN users u ON r.user_id = u.id " +
                     "JOIN products p ON r.product_id = p.id " +
                     "WHERE r.id = ?";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, reviewId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    ReviewModel rv = mapReviewFromResultSet(rs);
                    rv.setUserName(rs.getString("full_name"));
                    rv.setAvatarUrl(rs.getString("avatar_url"));
                    rv.setProductName(rs.getString("product_name"));
                    rv.setProductImage(rs.getString("product_image"));
                    return rv;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

    @Override
    public List<ReviewModel> findAllReviews(String sentimentFilter, String keyword, int page, int pageSize) {
        return findAllReviews(sentimentFilter, keyword, null, null, null, null, page, pageSize);
    }

    @Override
    public List<ReviewModel> findAllReviews(String sentimentFilter, String keyword, Long productId, int page, int pageSize) {
        return findAllReviews(sentimentFilter, keyword, productId, null, null, null, page, pageSize);
    }

    @Override
    public List<ReviewModel> findAllReviews(String sentimentFilter, String keyword, Long productId,
                                            String ratingFilter, String replyStatus, String sortBy,
                                            int page, int pageSize) {
        List<ReviewModel> list = new ArrayList<>();
        StringBuilder sql = new StringBuilder(
                "SELECT r.*, u.full_name, u.avatar_url, p.name AS product_name, p.image_url AS product_image " +
                "FROM reviews r " +
                "JOIN users u ON r.user_id = u.id " +
                "JOIN products p ON r.product_id = p.id WHERE 1=1 "
        );

        List<Object> params = new ArrayList<>();
        appendReviewFilters(sql, params, sentimentFilter, keyword, productId, ratingFilter, replyStatus);

        if ("rating_asc".equalsIgnoreCase(sortBy)) {
            sql.append("ORDER BY r.rating ASC, r.created_at DESC ");
        } else if ("rating_desc".equalsIgnoreCase(sortBy)) {
            sql.append("ORDER BY r.rating DESC, r.created_at DESC ");
        } else if ("unreplied_first".equalsIgnoreCase(sortBy)) {
            sql.append("ORDER BY CASE WHEN r.reply IS NULL OR TRIM(r.reply) = '' THEN 0 ELSE 1 END ASC, r.created_at DESC ");
        } else {
            sql.append("ORDER BY r.created_at DESC ");
        }

        sql.append("LIMIT ? OFFSET ?");
        int offset = Math.max(0, (page - 1) * pageSize);
        params.add(pageSize);
        params.add(offset);

        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                ps.setObject(i + 1, params.get(i));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    ReviewModel rv = mapReviewFromResultSet(rs);
                    rv.setUserName(rs.getString("full_name"));
                    rv.setAvatarUrl(rs.getString("avatar_url"));
                    rv.setProductName(rs.getString("product_name"));
                    rv.setProductImage(rs.getString("product_image"));
                    list.add(rv);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    @Override
    public int countReviews(String sentimentFilter, String keyword) {
        return countReviews(sentimentFilter, keyword, null, null, null);
    }

    @Override
    public int countReviews(String sentimentFilter, String keyword, Long productId) {
        return countReviews(sentimentFilter, keyword, productId, null, null);
    }

    @Override
    public int countReviews(String sentimentFilter, String keyword, Long productId,
                            String ratingFilter, String replyStatus) {
        StringBuilder sql = new StringBuilder(
                "SELECT COUNT(*) FROM reviews r " +
                "JOIN users u ON r.user_id = u.id " +
                "JOIN products p ON r.product_id = p.id WHERE 1=1 "
        );

        List<Object> params = new ArrayList<>();
        appendReviewFilters(sql, params, sentimentFilter, keyword, productId, ratingFilter, replyStatus);

        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                ps.setObject(i + 1, params.get(i));
            }
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getInt(1);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return 0;
    }

    @Override
    public int countUnrepliedReviews() {
        return countReviews("ALL", null, null, null, "UNREPLIED");
    }

    private void appendReviewFilters(StringBuilder sql, List<Object> params,
                                     String sentimentFilter, String keyword, Long productId,
                                     String ratingFilter, String replyStatus) {
        if (sentimentFilter != null && !sentimentFilter.trim().isEmpty() && !"ALL".equalsIgnoreCase(sentimentFilter)) {
            sql.append("AND r.sentiment = ? ");
            params.add(sentimentFilter.trim().toUpperCase());
        }

        if (productId != null && productId > 0) {
            sql.append("AND r.product_id = ? ");
            params.add(productId);
        }

        if (ratingFilter != null && !ratingFilter.trim().isEmpty() && !"ALL".equalsIgnoreCase(ratingFilter)) {
            if ("LOW".equalsIgnoreCase(ratingFilter.trim())) {
                sql.append("AND r.rating <= 2 ");
            } else {
                try {
                    int star = Integer.parseInt(ratingFilter.trim());
                    if (star >= 1 && star <= 5) {
                        sql.append("AND r.rating = ? ");
                        params.add(star);
                    }
                } catch (NumberFormatException ignored) {}
            }
        }

        if (replyStatus != null && !replyStatus.trim().isEmpty() && !"ALL".equalsIgnoreCase(replyStatus)) {
            String rs = replyStatus.trim().toUpperCase();
            if ("UNREPLIED".equals(rs)) {
                sql.append("AND (r.reply IS NULL OR TRIM(r.reply) = '') ");
            } else if ("REPLIED".equals(rs)) {
                sql.append("AND r.reply IS NOT NULL AND TRIM(r.reply) <> '' ");
            } else if ("AI_REPLIED".equals(rs)) {
                sql.append("AND r.reply IS NOT NULL AND TRIM(r.reply) <> '' AND r.reply_by = 'AI_AGENT' ");
            } else if ("ADMIN_REPLIED".equals(rs)) {
                sql.append("AND r.reply IS NOT NULL AND TRIM(r.reply) <> '' AND (r.reply_by IS NULL OR r.reply_by <> 'AI_AGENT') ");
            }
        }

        if (keyword != null && !keyword.trim().isEmpty()) {
            sql.append("AND (p.name LIKE ? OR u.full_name LIKE ? OR r.comment LIKE ? OR CAST(r.order_id AS CHAR) LIKE ?) ");
            String searchPattern = "%" + keyword.trim() + "%";
            params.add(searchPattern);
            params.add(searchPattern);
            params.add(searchPattern);
            params.add(searchPattern);
        }
    }

    @Override
    public List<ProductReviewSummaryDTO> getProductReviewSummaries() {
        List<ProductReviewSummaryDTO> list = new ArrayList<>();
        String sql = "SELECT p.id AS product_id, p.name AS product_name, p.image_url AS product_image, " +
                "COALESCE(c.name, 'Trái cây tươi') AS category_name, " +
                "COUNT(r.id) AS total_reviews, " +
                "ROUND(AVG(r.rating), 1) AS avg_rating, " +
                "SUM(CASE WHEN r.rating = 5 THEN 1 ELSE 0 END) AS star5, " +
                "SUM(CASE WHEN r.rating = 4 THEN 1 ELSE 0 END) AS star4, " +
                "SUM(CASE WHEN r.rating = 3 THEN 1 ELSE 0 END) AS star3, " +
                "SUM(CASE WHEN r.rating = 2 THEN 1 ELSE 0 END) AS star2, " +
                "SUM(CASE WHEN r.rating = 1 THEN 1 ELSE 0 END) AS star1, " +
                "SUM(CASE WHEN r.sentiment = 'POSITIVE' THEN 1 ELSE 0 END) AS pos_count, " +
                "SUM(CASE WHEN r.sentiment = 'NEUTRAL' THEN 1 ELSE 0 END) AS neu_count, " +
                "SUM(CASE WHEN r.sentiment = 'NEGATIVE' THEN 1 ELSE 0 END) AS neg_count, " +
                "(SELECT COUNT(*) FROM order_claims oc WHERE oc.product_id = p.id) AS claim_count, " +
                "GROUP_CONCAT(r.comment ORDER BY r.created_at DESC SEPARATOR ' || ') AS all_comments " +
                "FROM products p " +
                "JOIN reviews r ON p.id = r.product_id " +
                "LEFT JOIN categories c ON p.category_id = c.id " +
                "GROUP BY p.id, p.name, p.image_url, c.name " +
                "ORDER BY neg_count DESC, total_reviews DESC, avg_rating ASC";

        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(mapProductSummaryRow(rs));
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    @Override
    public ProductReviewSummaryDTO getProductReviewSummaryById(Long productId) {
        if (productId == null) return null;
        String sql = "SELECT p.id AS product_id, p.name AS product_name, p.image_url AS product_image, " +
                "COALESCE(c.name, 'Trái cây tươi') AS category_name, " +
                "COUNT(r.id) AS total_reviews, " +
                "COALESCE(ROUND(AVG(r.rating), 1), 0.0) AS avg_rating, " +
                "COALESCE(SUM(CASE WHEN r.rating = 5 THEN 1 ELSE 0 END), 0) AS star5, " +
                "COALESCE(SUM(CASE WHEN r.rating = 4 THEN 1 ELSE 0 END), 0) AS star4, " +
                "COALESCE(SUM(CASE WHEN r.rating = 3 THEN 1 ELSE 0 END), 0) AS star3, " +
                "COALESCE(SUM(CASE WHEN r.rating = 2 THEN 1 ELSE 0 END), 0) AS star2, " +
                "COALESCE(SUM(CASE WHEN r.rating = 1 THEN 1 ELSE 0 END), 0) AS star1, " +
                "COALESCE(SUM(CASE WHEN r.sentiment = 'POSITIVE' THEN 1 ELSE 0 END), 0) AS pos_count, " +
                "COALESCE(SUM(CASE WHEN r.sentiment = 'NEUTRAL' THEN 1 ELSE 0 END), 0) AS neu_count, " +
                "COALESCE(SUM(CASE WHEN r.sentiment = 'NEGATIVE' THEN 1 ELSE 0 END), 0) AS neg_count, " +
                "(SELECT COUNT(*) FROM order_claims oc WHERE oc.product_id = p.id) AS claim_count, " +
                "GROUP_CONCAT(r.comment ORDER BY r.created_at DESC SEPARATOR ' || ') AS all_comments " +
                "FROM products p " +
                "LEFT JOIN reviews r ON p.id = r.product_id " +
                "LEFT JOIN categories c ON p.category_id = c.id " +
                "WHERE p.id = ? " +
                "GROUP BY p.id, p.name, p.image_url, c.name";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, productId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapProductSummaryRow(rs);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

    private ProductReviewSummaryDTO mapProductSummaryRow(ResultSet rs) throws Exception {
        ProductReviewSummaryDTO dto = new ProductReviewSummaryDTO();
        dto.setProductId(rs.getLong("product_id"));
        dto.setProductName(rs.getString("product_name"));
        dto.setProductImage(rs.getString("product_image"));
        dto.setCategoryName(rs.getString("category_name"));
        dto.setTotalReviews(rs.getInt("total_reviews"));
        dto.setAvgRating(rs.getDouble("avg_rating"));
        dto.setStar5Count(rs.getInt("star5"));
        dto.setStar4Count(rs.getInt("star4"));
        dto.setStar3Count(rs.getInt("star3"));
        dto.setStar2Count(rs.getInt("star2"));
        dto.setStar1Count(rs.getInt("star1"));
        dto.setPositiveCount(rs.getInt("pos_count"));
        dto.setNeutralCount(rs.getInt("neu_count"));
        dto.setNegativeCount(rs.getInt("neg_count"));
        dto.setClaimCount(rs.getInt("claim_count"));

        String allComments = rs.getString("all_comments");
        populateProductReviewInsights(dto, allComments != null ? allComments : "");
        return dto;
    }

    private void populateProductReviewInsights(ProductReviewSummaryDTO dto, String rawComments) {
        String lower = rawComments.toLowerCase();

        // 1. Trích xuất các điểm khách khen ngợi nhiều nhất từ nội dung bình luận
        Set<String> praised = new LinkedHashSet<>();
        if (lower.contains("ngọt") || lower.contains("đậm đà")) praised.add("Ngọt đậm tự nhiên");
        if (lower.contains("tươi") || lower.contains("mới")) praised.add("Độ tươi mới cao");
        if (lower.contains("giòn") || lower.contains("chắc")) praised.add("Giòn chắc quả");
        if (lower.contains("mọng") || lower.contains("nhiều nước")) praised.add("Mọng nước");
        if (lower.contains("đóng gói") || lower.contains("cẩn thận") || lower.contains("đẹp")) praised.add("Đóng gói kỹ");
        if (lower.contains("giao nhanh") || lower.contains("đúng giờ") || lower.contains("nhiệt tình")) praised.add("Giao hàng nhanh");
        if (praised.isEmpty() && dto.getPositiveCount() > 0) {
            praised.add("Hương vị tươi ngon");
            praised.add("Đúng mô tả");
        }
        dto.setPraisedKeywords(String.join(", ", praised));

        // 2. Trích xuất các điểm khách phàn nàn / góp ý
        Set<String> complained = new LinkedHashSet<>();
        if (lower.contains("dập") || lower.contains("nát") || lower.contains("móp") || lower.contains("vỡ")) complained.add("Cấn dập khi vận chuyển");
        if (lower.contains("chua") || lower.contains("nhạt") || lower.contains("chát")) complained.add("Khẩu vị hơi chua/nhạt");
        if (lower.contains("héo") || lower.contains("mềm") || lower.contains("nhăn")) complained.add("Vỏ hơi héo/mềm");
        if (lower.contains("sượng") || lower.contains("xanh") || lower.contains("chưa chín")) complained.add("Quả còn xanh/hơi sượng");
        if (lower.contains("hỏng") || lower.contains("thối") || lower.contains("úng") || lower.contains("sâu")) complained.add("Có quả úng/hỏng bên trong");
        if (lower.contains("chậm") || lower.contains("trễ") || lower.contains("lâu")) complained.add("Giao hàng trễ giờ");
        dto.setComplainedKeywords(complained.isEmpty() ? "Chưa ghi nhận phản ánh tiêu cực" : String.join(", ", complained));

        // 3. Phân loại trạng thái kiểm soát chất lượng sản phẩm
        double avg = dto.getAvgRating();
        int negRate = dto.getNegativeRate();
        int negCount = dto.getNegativeCount();
        int claims = dto.getClaimCount();

        if (avg < 3.6 || negRate >= 25 || negCount >= 3 || claims >= 2) {
            dto.setQualityStatus("CRITICAL_CHECK");
            dto.setQualityBadgeLabel("Cần kiểm tra lô hàng");
            dto.setAdminActionRecommendation("Kiểm tra ngay khâu chọn lọc tại kho, bọc thêm lưới xốp chống sốc và rà soát nhiệt độ bảo quản 4°C.");
        } else if (avg < 4.3 || negCount >= 1 || claims >= 1) {
            dto.setQualityStatus("WARNING");
            dto.setQualityBadgeLabel("Theo dõi độ đồng đều");
            dto.setAdminActionRecommendation("Lưu ý phân loại kỹ độ chín/độ ngọt trước khi đóng hộp và nhắc Shipper nhẹ tay khi vận chuyển.");
        } else if (avg >= 4.6 && dto.getTotalReviews() >= 4) {
            dto.setQualityStatus("EXCELLENT");
            dto.setQualityBadgeLabel("Chất lượng xuất sắc");
            dto.setAdminActionRecommendation("Sản phẩm đạt độ hài lòng rất cao, phù hợp đẩy mạnh lên Banner Trang chủ & Gợi ý AI.");
        } else {
            dto.setQualityStatus("GOOD");
            dto.setQualityBadgeLabel("Chất lượng ổn định");
            dto.setAdminActionRecommendation("Duy trì tiêu chuẩn nhập kho và quy cách bảo quản hiện tại.");
        }

        // 4. Tổng hợp nhận định tự động
        StringBuilder summary = new StringBuilder();
        summary.append(String.format("Đạt %.1f/5⭐ từ %d đánh giá (%d%% hài lòng). ", avg, dto.getTotalReviews(), dto.getPositiveRate()));
        if (!praised.isEmpty()) {
            summary.append("Khách khen: ").append(dto.getPraisedKeywords()).append(". ");
        }
        if (!complained.isEmpty()) {
            summary.append("Cần lưu ý: ").append(dto.getComplainedKeywords()).append(".");
        }
        dto.setAutoInsightSummary(summary.toString().trim());
    }

    private ReviewModel mapReviewFromResultSet(ResultSet rs) throws Exception {
        ReviewModel rv = new ReviewModel();
        rv.setId(rs.getLong("id"));
        rv.setUserId(rs.getLong("user_id"));
        rv.setProductId(rs.getLong("product_id"));
        rv.setOrderId(rs.getLong("order_id"));
        rv.setRating(rs.getInt("rating"));
        rv.setComment(rs.getString("comment"));
        rv.setCreatedAt(rs.getTimestamp("created_at"));
        rv.setImageUrl(rs.getString("image_url"));
        rv.setReply(rs.getString("reply"));
        rv.setReplyBy(rs.getString("reply_by"));
        rv.setReplyAt(rs.getTimestamp("reply_at"));
        rv.setSentiment(rs.getString("sentiment"));
        rv.setIsReported(rs.getBoolean("is_reported"));
        return rv;
    }
}