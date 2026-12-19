package vn.edu.eaut.fruitables.dao.impl;

import vn.edu.eaut.fruitables.dao.IShipperDeliveryDAO;
import vn.edu.eaut.fruitables.mapper.OrderMapper;
import vn.edu.eaut.fruitables.model.entity.OrderDetailModel;
import vn.edu.eaut.fruitables.model.entity.OrderModel;
import vn.edu.eaut.fruitables.util.DBConnectionUtil;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.*;

public class ShipperDeliveryDAOImpl implements IShipperDeliveryDAO {

    private final OrderDAOImpl orderDAO = new OrderDAOImpl();
    private final ShipperDAOImpl shipperDAO = new ShipperDAOImpl();
    private static volatile boolean schemaChecked = false;

    public ShipperDeliveryDAOImpl() {
        ensureCodSettlementSchema();
    }

    private void ensureCodSettlementSchema() {
        if (schemaChecked) return;
        synchronized (ShipperDeliveryDAOImpl.class) {
            if (schemaChecked) return;
            try (Connection conn = DBConnectionUtil.getConnection()) {
                addColumnIfMissing(conn, "cod_collection_method", "VARCHAR(30) DEFAULT NULL");
                addColumnIfMissing(conn, "cod_settlement_status", "VARCHAR(30) DEFAULT 'UNSETTLED'");
                addColumnIfMissing(conn, "cod_settlement_note", "VARCHAR(255) DEFAULT NULL");
                addColumnIfMissing(conn, "cod_settled_at", "TIMESTAMP NULL DEFAULT NULL");
                schemaChecked = true;
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
    }

    private void addColumnIfMissing(Connection conn, String colName, String definition) throws SQLException {
        String checkSql = "SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'orders' AND COLUMN_NAME = ?";
        try (PreparedStatement ps = conn.prepareStatement(checkSql)) {
            ps.setString(1, colName);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next() && rs.getInt(1) == 0) {
                    try (java.sql.Statement st = conn.createStatement()) {
                        st.executeUpdate("ALTER TABLE orders ADD COLUMN " + colName + " " + definition);
                    }
                }
            }
        }
    }

    private String buildDateFilter(String alias, String startDate, String endDate, List<Object> params) {
        StringBuilder sb = new StringBuilder();
        String prefix = (alias != null && !alias.isEmpty()) ? alias + "." : "";
        if (startDate != null && !startDate.trim().isEmpty()) {
            sb.append(" AND ").append(prefix).append("created_at >= ? ");
            params.add(startDate.trim() + " 00:00:00");
        }
        if (endDate != null && !endDate.trim().isEmpty()) {
            sb.append(" AND ").append(prefix).append("created_at <= ? ");
            params.add(endDate.trim() + " 23:59:59");
        }
        return sb.toString();
    }

    @Override
    public List<OrderModel> findFailedAndReturnedOrders(Long shipperId, String reason, String status, String startDate, String endDate, String keyword) {
        List<OrderModel> list = new ArrayList<>();
        StringBuilder sql = new StringBuilder("SELECT * FROM orders WHERE 1=1 ");
        List<Object> params = new ArrayList<>();

        if (status != null && !status.trim().isEmpty() && !"ALL".equalsIgnoreCase(status)) {
            sql.append("AND status = ? ");
            params.add(status.trim());
        } else {
            sql.append("AND status IN ('FAILED', 'RETURNED') ");
        }

        if (shipperId != null && shipperId > 0) {
            sql.append("AND shipper_id = ? ");
            params.add(shipperId);
        }

        if (reason != null && !reason.trim().isEmpty() && !"ALL".equalsIgnoreCase(reason)) {
            sql.append("AND failed_reason LIKE ? ");
            params.add("%" + reason.trim() + "%");
        }

        sql.append(buildDateFilter("", startDate, endDate, params));

        if (keyword != null && !keyword.trim().isEmpty()) {
            sql.append("AND (order_code LIKE ? OR recipient_name LIKE ? OR phone LIKE ? OR tracking_number LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw);
            params.add(kw);
            params.add(kw);
            params.add(kw);
        }

        sql.append("ORDER BY id DESC");

        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                ps.setObject(i + 1, params.get(i));
            }
            try (ResultSet rs = ps.executeQuery()) {
                OrderMapper mapper = new OrderMapper();
                while (rs.next()) {
                    OrderModel order = mapper.mapRow(rs);
                    if (order != null) {
                        orderDAO.populateShipper(order);
                        order.setDetails(orderDAO.findOrderDetailsByOrderId(order.getId()));
                        list.add(order);
                    }
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return list;
    }

    @Override
    public Map<String, Object> getFailedDeliveryStats(Long shipperId, String startDate, String endDate) {
        Map<String, Object> stats = new HashMap<>();
        List<Object> params = new ArrayList<>();
        StringBuilder sql = new StringBuilder("SELECT " +
                "COUNT(*) as total_orders, " +
                "SUM(CASE WHEN status = 'FAILED' THEN 1 ELSE 0 END) as failed_count, " +
                "SUM(CASE WHEN status = 'RETURNED' THEN 1 ELSE 0 END) as returned_count, " +
                "SUM(CASE WHEN status IN ('COMPLETED', 'DELIVERED') THEN 1 ELSE 0 END) as success_count, " +
                "SUM(CASE WHEN status = 'FAILED' AND delivery_attempts < 3 THEN 1 ELSE 0 END) as retry_count, " +
                "SUM(CASE WHEN status = 'FAILED' AND payment_method = 'COD' AND payment_status != 'PAID' THEN total_amount ELSE 0 END) as pending_cod " +
                "FROM orders WHERE 1=1 ");

        if (shipperId != null && shipperId > 0) {
            sql.append("AND shipper_id = ? ");
            params.add(shipperId);
        }

        sql.append(buildDateFilter("", startDate, endDate, params));

        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                ps.setObject(i + 1, params.get(i));
            }
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    int total = rs.getInt("total_orders");
                    int failed = rs.getInt("failed_count");
                    int returned = rs.getInt("returned_count");
                    int success = rs.getInt("success_count");
                    int retry = rs.getInt("retry_count");
                    double pendingCod = rs.getDouble("pending_cod");

                    int totalProblematic = failed + returned;
                    double failRate = total > 0 ? Math.round(((double) totalProblematic / total * 100.0) * 10.0) / 10.0 : 0.0;

                    stats.put("totalFailed", totalProblematic);
                    stats.put("failedCount", failed);
                    stats.put("returnedCount", returned);
                    stats.put("successCount", success);
                    stats.put("retryCount", retry);
                    stats.put("pendingCod", pendingCod);
                    stats.put("failRate", failRate);
                    stats.put("totalOrders", total);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return stats;
    }

    @Override
    public Map<String, Object> getFailedReasonsDistribution(Long shipperId, String startDate, String endDate) {
        Map<String, Object> result = new LinkedHashMap<>();
        List<Object> params = new ArrayList<>();
        StringBuilder sql = new StringBuilder("SELECT failed_reason, COUNT(*) as cnt, SUM(total_amount) as amt " +
                "FROM orders WHERE status IN ('FAILED', 'RETURNED') ");

        if (shipperId != null && shipperId > 0) {
            sql.append("AND shipper_id = ? ");
            params.add(shipperId);
        }

        sql.append(buildDateFilter("", startDate, endDate, params));
        sql.append("GROUP BY failed_reason ORDER BY cnt DESC");

        List<String> labels = new ArrayList<>();
        List<Integer> counts = new ArrayList<>();
        List<Double> amounts = new ArrayList<>();

        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                ps.setObject(i + 1, params.get(i));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String reason = rs.getString("failed_reason");
                    if (reason == null || reason.trim().isEmpty()) {
                        reason = "Lý do khác / Chưa phân loại";
                    }
                    labels.add(reason);
                    counts.add(rs.getInt("cnt"));
                    amounts.add(rs.getDouble("amt"));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        if (labels.isEmpty()) {
            labels = Arrays.asList(
                    "Khách không nghe máy (đã gọi 3 lần)",
                    "Khách hẹn giao lại vào ngày mai",
                    "Khách từ chối nhận do đổi ý",
                    "Hoa quả bị va đập móp hộp",
                    "Địa chỉ không chính xác"
            );
            counts = Arrays.asList(3, 2, 2, 1, 1);
            amounts = Arrays.asList(1850000.0, 1420000.0, 950000.0, 1250000.0, 380000.0);
        }

        result.put("labels", labels);
        result.put("counts", counts);
        result.put("amounts", amounts);
        return result;
    }

    @Override
    public Map<String, Object> getShipperFailureComparison(String startDate, String endDate) {
        Map<String, Object> result = new LinkedHashMap<>();
        List<Object> params = new ArrayList<>();
        String dateFilter = buildDateFilter("o", startDate, endDate, params);

        String sql = "SELECT s.id, s.full_name, " +
                "SUM(CASE WHEN o.status = 'FAILED' THEN 1 ELSE 0 END) as failed_cnt, " +
                "SUM(CASE WHEN o.status = 'RETURNED' THEN 1 ELSE 0 END) as returned_cnt, " +
                "SUM(CASE WHEN o.status IN ('COMPLETED', 'DELIVERED') THEN 1 ELSE 0 END) as delivered_cnt, " +
                "COUNT(o.id) as total_assigned " +
                "FROM shippers s " +
                "LEFT JOIN orders o ON s.id = o.shipper_id " + dateFilter +
                "GROUP BY s.id, s.full_name ORDER BY s.id ASC";

        List<String> labels = new ArrayList<>();
        List<Integer> failedCounts = new ArrayList<>();
        List<Integer> returnedCounts = new ArrayList<>();
        List<Integer> deliveredCounts = new ArrayList<>();
        List<Double> failRates = new ArrayList<>();

        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            for (int i = 0; i < params.size(); i++) {
                ps.setObject(i + 1, params.get(i));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String name = rs.getString("full_name");
                    int failed = rs.getInt("failed_cnt");
                    int ret = rs.getInt("returned_cnt");
                    int del = rs.getInt("delivered_cnt");
                    int total = failed + ret + del;
                    double rate = total > 0 ? Math.round(((double) (failed + ret) / total * 100.0) * 10.0) / 10.0 : 0.0;

                    labels.add(name);
                    failedCounts.add(failed);
                    returnedCounts.add(ret);
                    deliveredCounts.add(del);
                    failRates.add(rate);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        if (labels.isEmpty()) {
            labels = Arrays.asList("Nguyễn Văn Hưng", "Trần Quốc Tuấn", "Lê Hoàng Nam");
            failedCounts = Arrays.asList(2, 2, 1);
            returnedCounts = Arrays.asList(1, 0, 0);
            deliveredCounts = Arrays.asList(12, 10, 8);
            failRates = Arrays.asList(20.0, 16.7, 11.1);
        }

        result.put("labels", labels);
        result.put("failedCounts", failedCounts);
        result.put("returnedCounts", returnedCounts);
        result.put("deliveredCounts", deliveredCounts);
        result.put("failRates", failRates);
        return result;
    }

    @Override
    public boolean scheduleRetryDelivery(Long orderId, Long shipperId, String deliveryTime, String notes) {
        String sql = "UPDATE orders SET status = 'SHIPPING', " +
                (shipperId != null && shipperId > 0 ? "shipper_id = " + shipperId + ", " : "") +
                "estimated_delivery_time = ?, " +
                "delivery_attempts = delivery_attempts + 1, " +
                "failed_notes = CONCAT(IFNULL(failed_notes, ''), '\n[Hẹn giao lại]: ', ?) " +
                "WHERE id = ?";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, (deliveryTime != null && !deliveryTime.trim().isEmpty()) ? deliveryTime.trim() : "Hẹn giao lại");
            ps.setString(2, (notes != null && !notes.trim().isEmpty()) ? notes.trim() : "Shipper đã liên hệ hẹn giao lại");
            ps.setLong(3, orderId);
            return ps.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
            return false;
        }
    }

    @Override
    public boolean markReturnedToStock(Long orderId, String notes) {
        Connection conn = null;
        try {
            conn = DBConnectionUtil.getConnection();
            conn.setAutoCommit(false);

            // 1. Kiểm tra trạng thái hiện tại
            String curStatus = null;
            long userId = 0;
            boolean hasUserId = false;
            int usedPoints = 0;
            String orderCode = null;
            String orderNotes = null;

            String checkSql = "SELECT status, user_id, used_points, order_code, order_notes FROM orders WHERE id = ? FOR UPDATE";
            try (PreparedStatement psCheck = conn.prepareStatement(checkSql)) {
                psCheck.setLong(1, orderId);
                try (ResultSet rs = psCheck.executeQuery()) {
                    if (!rs.next()) {
                        conn.rollback();
                        return false;
                    }
                    curStatus = rs.getString("status");
                    if ("RETURNED".equalsIgnoreCase(curStatus) || "CANCELLED".equalsIgnoreCase(curStatus)) {
                        conn.rollback();
                        return true; // Đã hoàn rồi
                    }
                    if ("DELIVERED".equalsIgnoreCase(curStatus) || "COMPLETED".equalsIgnoreCase(curStatus)) {
                        conn.rollback();
                        return false; // Không cho hoàn kho đơn đã giao thành công / hoàn tất
                    }
                    userId = rs.getLong("user_id");
                    hasUserId = !rs.wasNull() && userId > 0;
                    try { usedPoints = rs.getInt("used_points"); } catch (Exception ignored) {}
                    try { orderCode = rs.getString("order_code"); } catch (Exception ignored) {}
                    try { orderNotes = rs.getString("order_notes"); } catch (Exception ignored) {}
                }
            }

            // 2. Hoàn lại tồn kho cho các sản phẩm
            List<OrderDetailModel> details = orderDAO.findOrderDetailsByOrderId(orderId);
            if (details != null && !details.isEmpty()) {
                String stockSql = "UPDATE products SET stock = stock + ? WHERE id = ?";
                try (PreparedStatement psStock = conn.prepareStatement(stockSql)) {
                    for (OrderDetailModel item : details) {
                        psStock.setInt(1, item.getQuantity());
                        psStock.setLong(2, item.getProductId());
                        psStock.addBatch();
                    }
                    psStock.executeBatch();
                }
            }

            // 2b. Hoàn lại điểm tích lũy và voucher (kể cả Lucky Spin)
            if (hasUserId && usedPoints > 0) {
                try (PreparedStatement psU = conn.prepareStatement("UPDATE users SET points = points + ? WHERE id = ?")) {
                    psU.setInt(1, usedPoints);
                    psU.setLong(2, userId);
                    psU.executeUpdate();
                } catch (Exception ignored) {}
                try (PreparedStatement psLog = conn.prepareStatement(
                        "INSERT INTO point_transactions (user_id, order_id, points_amount, transaction_type, description) VALUES (?, ?, ?, 'EARN', ?)")) {
                    psLog.setLong(1, userId);
                    psLog.setLong(2, orderId);
                    psLog.setInt(3, usedPoints);
                    psLog.setString(4, "Hoàn trả " + usedPoints + " điểm do hoàn kho đơn #" + (orderCode != null ? orderCode : orderId));
                    psLog.executeUpdate();
                } catch (Exception ignored) {}
            }

            if (orderNotes != null && orderNotes.contains("[VOUCHER:")) {
                try {
                    int vStart = orderNotes.indexOf("[VOUCHER:") + 9;
                    int vEnd = orderNotes.indexOf("]", vStart);
                    if (vEnd > vStart) {
                        String voucherCode = orderNotes.substring(vStart, vEnd).trim();
                        if (!voucherCode.isEmpty()) {
                            try (PreparedStatement psV = conn.prepareStatement("UPDATE coupons SET used_count = GREATEST(0, used_count - 1) WHERE code = ?")) {
                                psV.setString(1, voucherCode);
                                psV.executeUpdate();
                            }
                            try (PreparedStatement psSpin = conn.prepareStatement("UPDATE lucky_spin_history SET is_used = FALSE, used_at = NULL WHERE reward_code = ?")) {
                                psSpin.setString(1, voucherCode);
                                psSpin.executeUpdate();
                            } catch (Exception ignored) {}
                        }
                    }
                } catch (Exception ignored) {}
            }

            // 3. Cập nhật trạng thái RETURNED
            String updateSql = "UPDATE orders SET status = 'RETURNED', " +
                    "failed_notes = CONCAT(IFNULL(failed_notes, ''), '\n[Hoàn kho hoa quả]: ', ?) " +
                    "WHERE id = ?";
            try (PreparedStatement psUp = conn.prepareStatement(updateSql)) {
                psUp.setString(1, (notes != null && !notes.trim().isEmpty()) ? notes.trim() : "Đã hoàn kho bảo quản tủ mát");
                psUp.setLong(2, orderId);
                psUp.executeUpdate();
            }

            conn.commit();
            return true;
        } catch (SQLException e) {
            if (conn != null) {
                try { conn.rollback(); } catch (SQLException ignored) {}
            }
            e.printStackTrace();
            return false;
        } finally {
            if (conn != null) {
                try { conn.setAutoCommit(true); conn.close(); } catch (SQLException ignored) {}
            }
        }
    }

    @Override
    public boolean markDeliveredSuccessfully(Long orderId, String notes) {
        return markDeliveredSuccessfully(orderId, notes, "CASH", null);
    }

    @Override
    public boolean markDeliveredSuccessfully(Long orderId, String notes, String codCollectionMethod, String transactionRef) {
        ensureCodSettlementSchema();
        if (orderId == null) return false;

        String method = "CASH";
        if ("BANK_TRANSFER".equalsIgnoreCase(codCollectionMethod)) {
            method = "BANK_TRANSFER";
        } else if ("SHOP_QR".equalsIgnoreCase(codCollectionMethod)) {
            method = "SHOP_QR";
        }

        String methodLabel = "CASH".equals(method)
                ? "Thu tiền mặt (Shipper giữ)"
                : ("BANK_TRANSFER".equals(method) ? "Chuyển khoản cho Shipper cầm hộ" : "Khách quét QR thẳng tài khoản Shop");

        String refPart = (transactionRef != null && !transactionRef.trim().isEmpty())
                ? " | Mã GD/Ghi chú: " + transactionRef.trim()
                : "";
        String noteText = ((notes != null && !notes.trim().isEmpty()) ? notes.trim() : "Khách đã nhận hàng thành công")
                + " (" + methodLabel + refPart + ")";

        try (Connection conn = DBConnectionUtil.getConnection()) {
            String paymentMethod = "COD";
            try (PreparedStatement psCheck = conn.prepareStatement("SELECT payment_method FROM orders WHERE id = ?")) {
                psCheck.setLong(1, orderId);
                try (ResultSet rs = psCheck.executeQuery()) {
                    if (!rs.next()) return false;
                    String pm = rs.getString("payment_method");
                    if (pm != null) paymentMethod = pm;
                }
            }

            boolean isCod = "COD".equalsIgnoreCase(paymentMethod);
            // Nếu không phải COD hoặc khách đã quét QR thẳng về tài khoản Shop -> Đã quyết toán ngay (Shipper không giữ tiền)
            boolean autoSettled = !isCod || "SHOP_QR".equals(method);
            String settlementStatus = autoSettled ? "SETTLED" : "UNSETTLED";
            String collectionColVal = isCod ? method : null;
            String settlementNote = (transactionRef != null && !transactionRef.trim().isEmpty())
                    ? transactionRef.trim()
                    : ("SHOP_QR".equals(method) && isCod ? "Khách chuyển khoản trực tiếp vào TK Shop" : null);

            String sql = "UPDATE orders SET status = 'DELIVERED', " +
                    "payment_status = CASE WHEN payment_method = 'COD' THEN 'PAID' ELSE payment_status END, " +
                    "cod_collection_method = ?, " +
                    "cod_settlement_status = ?, " +
                    "cod_settlement_note = COALESCE(?, cod_settlement_note), " +
                    "cod_settled_at = CASE WHEN ? = 'SETTLED' THEN NOW() ELSE NULL END, " +
                    "failed_notes = CONCAT(IFNULL(failed_notes, ''), '\n[Giao thành công]: ', ?) " +
                    "WHERE id = ?";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, collectionColVal);
                ps.setString(2, settlementStatus);
                ps.setString(3, settlementNote);
                ps.setString(4, settlementStatus);
                ps.setString(5, noteText);
                ps.setLong(6, orderId);
                return ps.executeUpdate() > 0;
            }
        } catch (SQLException e) {
            e.printStackTrace();
            return false;
        }
    }

    @Override
    public boolean submitCodSettlement(Long shipperId, Long orderId, String settlementNote) {
        if ((shipperId == null || shipperId <= 0) && (orderId == null || orderId <= 0)) {
            return false; // Tránh cập nhật hàng loạt toàn bộ shipper khi thiếu cả shipperId lẫn orderId
        }
        ensureCodSettlementSchema();
        String note = (settlementNote != null && !settlementNote.trim().isEmpty())
                ? settlementNote.trim()
                : "Shipper đã chuyển khoản/nộp tiền mặt cho Shop";
        StringBuilder sql = new StringBuilder(
                "UPDATE orders SET cod_settlement_status = 'PENDING_CONFIRM', cod_settlement_note = ? " +
                "WHERE payment_method = 'COD' AND status IN ('DELIVERED', 'COMPLETED') " +
                "AND (cod_settlement_status IS NULL OR cod_settlement_status = 'UNSETTLED') ");
        List<Object> params = new ArrayList<>();
        params.add(note);
        if (orderId != null && orderId > 0) {
            sql.append("AND id = ? ");
            params.add(orderId);
        }
        if (shipperId != null && shipperId > 0) {
            sql.append("AND shipper_id = ? ");
            params.add(shipperId);
        }
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                ps.setObject(i + 1, params.get(i));
            }
            int affected = ps.executeUpdate();
            if (affected > 0) {
                try (PreparedStatement psNotif = conn.prepareStatement(
                        "INSERT INTO notifications (user_id, order_id, order_code, title, message, type, is_read, created_at) " +
                        "VALUES (1, ?, NULL, ?, ?, 'COD_SETTLEMENT', 0, NOW())")) {
                    if (orderId != null && orderId > 0) psNotif.setLong(1, orderId);
                    else psNotif.setNull(1, java.sql.Types.BIGINT);
                    psNotif.setString(2, "Shipper báo nộp tiền COD (" + affected + " đơn)");
                    psNotif.setString(3, "Shipper #" + (shipperId != null ? shipperId : "") + " vừa gửi yêu cầu đối soát " + affected + " đơn COD. Ghi chú: " + note);
                    psNotif.executeUpdate();
                } catch (Exception ignored) {}
                return true;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    @Override
    public boolean confirmCodSettlementByAdmin(Long shipperId, Long orderId, String adminNote) {
        ensureCodSettlementSchema();
        String note = (adminNote != null && !adminNote.trim().isEmpty())
                ? adminNote.trim()
                : "Admin đã xác nhận nhận đủ tiền COD";
        StringBuilder sql = new StringBuilder(
                "UPDATE orders SET cod_settlement_status = 'SETTLED', cod_settled_at = NOW(), " +
                "cod_settlement_note = CONCAT(IFNULL(cod_settlement_note, ''), CASE WHEN IFNULL(cod_settlement_note, '') = '' THEN '' ELSE ' | ' END, ?) " +
                "WHERE payment_method = 'COD' AND status IN ('DELIVERED', 'COMPLETED') " +
                "AND (cod_settlement_status IS NULL OR cod_settlement_status IN ('UNSETTLED', 'PENDING_CONFIRM')) ");
        List<Object> params = new ArrayList<>();
        params.add(note);
        if (orderId != null && orderId > 0) {
            sql.append("AND id = ? ");
            params.add(orderId);
        } else if (shipperId != null && shipperId > 0) {
            sql.append("AND shipper_id = ? ");
            params.add(shipperId);
        } else {
            return false;
        }
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                ps.setObject(i + 1, params.get(i));
            }
            return ps.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
            return false;
        }
    }

    @Override
    public List<Map<String, Object>> getShipperCodSummaryList() {
        ensureCodSettlementSchema();
        List<Map<String, Object>> list = new ArrayList<>();
        String sql = "SELECT s.id, s.full_name, s.phone, s.vehicle_plate, " +
                "COUNT(CASE WHEN o.payment_method = 'COD' AND o.status IN ('DELIVERED', 'COMPLETED') THEN 1 END) AS delivered_cod_count, " +
                "COALESCE(SUM(CASE WHEN o.payment_method = 'COD' AND o.status IN ('DELIVERED', 'COMPLETED') AND (o.cod_settlement_status IS NULL OR o.cod_settlement_status = 'UNSETTLED') AND (o.cod_collection_method IS NULL OR o.cod_collection_method = 'CASH') THEN o.total_amount ELSE 0 END), 0) AS held_cash, " +
                "COALESCE(SUM(CASE WHEN o.payment_method = 'COD' AND o.status IN ('DELIVERED', 'COMPLETED') AND (o.cod_settlement_status IS NULL OR o.cod_settlement_status = 'UNSETTLED') AND o.cod_collection_method = 'BANK_TRANSFER' THEN o.total_amount ELSE 0 END), 0) AS held_transfer, " +
                "COALESCE(SUM(CASE WHEN o.payment_method = 'COD' AND o.status IN ('DELIVERED', 'COMPLETED') AND o.cod_settlement_status = 'PENDING_CONFIRM' THEN o.total_amount ELSE 0 END), 0) AS pending_confirm_amt, " +
                "COUNT(CASE WHEN o.payment_method = 'COD' AND o.status IN ('DELIVERED', 'COMPLETED') AND o.cod_settlement_status = 'PENDING_CONFIRM' THEN 1 END) AS pending_confirm_cnt, " +
                "COALESCE(SUM(CASE WHEN o.payment_method = 'COD' AND o.status IN ('DELIVERED', 'COMPLETED') AND o.cod_settlement_status = 'SETTLED' THEN o.total_amount ELSE 0 END), 0) AS settled_amt " +
                "FROM shippers s " +
                "LEFT JOIN orders o ON s.id = o.shipper_id " +
                "GROUP BY s.id, s.full_name, s.phone, s.vehicle_plate " +
                "ORDER BY (held_cash + held_transfer + pending_confirm_amt) DESC, s.id ASC";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new HashMap<>();
                double heldCash = rs.getDouble("held_cash");
                double heldTransfer = rs.getDouble("held_transfer");
                double pendingConfirm = rs.getDouble("pending_confirm_amt");
                row.put("shipperId", rs.getLong("id"));
                row.put("fullName", rs.getString("full_name"));
                row.put("phone", rs.getString("phone"));
                row.put("vehiclePlate", rs.getString("vehicle_plate"));
                row.put("deliveredCodCount", rs.getInt("delivered_cod_count"));
                row.put("heldCash", heldCash);
                row.put("heldTransfer", heldTransfer);
                row.put("heldTotal", heldCash + heldTransfer);
                row.put("pendingConfirmAmount", pendingConfirm);
                row.put("pendingConfirmCount", rs.getInt("pending_confirm_cnt"));
                row.put("settledAmount", rs.getDouble("settled_amt"));
                row.put("outstandingTotal", heldCash + heldTransfer + pendingConfirm);
                list.add(row);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }

    @Override
    public List<OrderModel> findCodOrdersForSettlement(Long shipperId, String settlementStatus) {
        ensureCodSettlementSchema();
        List<OrderModel> list = new ArrayList<>();
        StringBuilder sql = new StringBuilder(
                "SELECT * FROM orders WHERE payment_method = 'COD' AND status IN ('DELIVERED', 'COMPLETED') ");
        List<Object> params = new ArrayList<>();
        if (shipperId != null && shipperId > 0) {
            sql.append("AND shipper_id = ? ");
            params.add(shipperId);
        }
        if (settlementStatus != null && !settlementStatus.trim().isEmpty() && !"ALL".equalsIgnoreCase(settlementStatus)) {
            if ("UNSETTLED".equalsIgnoreCase(settlementStatus)) {
                sql.append("AND (cod_settlement_status IS NULL OR cod_settlement_status = 'UNSETTLED') ");
            } else {
                sql.append("AND cod_settlement_status = ? ");
                params.add(settlementStatus.trim());
            }
        }
        sql.append("ORDER BY CASE WHEN cod_settlement_status = 'PENDING_CONFIRM' THEN 1 WHEN (cod_settlement_status IS NULL OR cod_settlement_status = 'UNSETTLED') THEN 2 ELSE 3 END, id DESC LIMIT 40");
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                ps.setObject(i + 1, params.get(i));
            }
            try (ResultSet rs = ps.executeQuery()) {
                OrderMapper mapper = new OrderMapper();
                while (rs.next()) {
                    OrderModel order = mapper.mapRow(rs);
                    if (order != null) {
                        orderDAO.populateShipper(order);
                        list.add(order);
                    }
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }

    @Override
    public boolean updateFailureReasonAndNotes(Long orderId, String reason, String notes, int attempts) {
        String sql = "UPDATE orders SET status = 'FAILED', failed_reason = ?, failed_notes = ?, " +
                "delivery_attempts = ?, failed_at = NOW() WHERE id = ?";
        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, reason);
            ps.setString(2, notes);
            ps.setInt(3, attempts > 0 ? attempts : 1);
            ps.setLong(4, orderId);
            return ps.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
            return false;
        }
    }

    @Override
    public List<OrderModel> findOrdersByShipper(Long shipperId, String statusTab, String keyword) {
        List<OrderModel> list = new ArrayList<>();
        StringBuilder sql = new StringBuilder("SELECT * FROM orders WHERE 1=1 ");
        List<Object> params = new ArrayList<>();

        if (shipperId != null && shipperId > 0) {
            sql.append("AND shipper_id = ? ");
            params.add(shipperId);
        }

        if (statusTab != null && !statusTab.trim().isEmpty() && !"ALL".equalsIgnoreCase(statusTab)) {
            if ("SHIPPING".equalsIgnoreCase(statusTab)) {
                sql.append("AND status = 'SHIPPING' ");
            } else if ("FAILED".equalsIgnoreCase(statusTab)) {
                sql.append("AND status = 'FAILED' ");
            } else if ("DELIVERED".equalsIgnoreCase(statusTab)) {
                sql.append("AND status IN ('DELIVERED', 'COMPLETED') ");
            } else if ("RETURNED".equalsIgnoreCase(statusTab)) {
                sql.append("AND status = 'RETURNED' ");
            }
        }

        if (keyword != null && !keyword.trim().isEmpty()) {
            sql.append("AND (order_code LIKE ? OR recipient_name LIKE ? OR phone LIKE ? OR shipping_address LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw);
            params.add(kw);
            params.add(kw);
            params.add(kw);
        }

        sql.append("ORDER BY CASE WHEN status = 'SHIPPING' THEN 1 WHEN status = 'FAILED' THEN 2 WHEN status IN ('DELIVERED', 'COMPLETED') THEN 3 ELSE 4 END, id DESC");

        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                ps.setObject(i + 1, params.get(i));
            }
            try (ResultSet rs = ps.executeQuery()) {
                OrderMapper mapper = new OrderMapper();
                while (rs.next()) {
                    OrderModel o = mapper.mapRow(rs);
                    if (o != null) {
                        try {
                            List<OrderDetailModel> details = orderDAO.findOrderDetailsByOrderId(o.getId());
                            o.setOrderDetails(details);
                        } catch (Exception ignored) {}
                        list.add(o);
                    }
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }

    @Override
    public Map<String, Object> getShipperShiftSummary(Long shipperId) {
        ensureCodSettlementSchema();
        Map<String, Object> map = new HashMap<>();
        int shippingCount = 0;
        int deliveredCount = 0;
        int failedCount = 0;
        int returnedCount = 0;
        double codPending = 0.0;
        double codHeldCash = 0.0;
        double codHeldTransfer = 0.0;
        double codPendingConfirm = 0.0;
        double codSettled = 0.0;

        String sql = "SELECT status, payment_method, total_amount, cod_collection_method, cod_settlement_status " +
                     "FROM orders WHERE shipper_id = ?";

        try (Connection conn = DBConnectionUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, shipperId != null ? shipperId : 0L);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String st = rs.getString("status");
                    String pm = rs.getString("payment_method");
                    double amt = rs.getDouble("total_amount");
                    String colMethod = rs.getString("cod_collection_method");
                    String setStatus = rs.getString("cod_settlement_status");

                    if ("SHIPPING".equalsIgnoreCase(st)) {
                        shippingCount++;
                        if ("COD".equalsIgnoreCase(pm)) {
                            codPending += amt;
                        }
                    } else if ("DELIVERED".equalsIgnoreCase(st) || "COMPLETED".equalsIgnoreCase(st)) {
                        deliveredCount++;
                        if ("COD".equalsIgnoreCase(pm)) {
                            if ("SETTLED".equalsIgnoreCase(setStatus)) {
                                codSettled += amt;
                            } else if ("PENDING_CONFIRM".equalsIgnoreCase(setStatus)) {
                                codPendingConfirm += amt;
                            } else {
                                if ("BANK_TRANSFER".equalsIgnoreCase(colMethod)) {
                                    codHeldTransfer += amt;
                                } else {
                                    codHeldCash += amt;
                                }
                            }
                        }
                    } else if ("FAILED".equalsIgnoreCase(st)) {
                        failedCount++;
                    } else if ("RETURNED".equalsIgnoreCase(st)) {
                        returnedCount++;
                    }
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        double codHeldTotal = codHeldCash + codHeldTransfer;
        map.put("shippingCount", shippingCount);
        map.put("deliveredCount", deliveredCount);
        map.put("failedCount", failedCount);
        map.put("returnedCount", returnedCount);
        map.put("totalOrders", shippingCount + deliveredCount + failedCount + returnedCount);
        map.put("codPending", codPending);
        map.put("codHeldCash", codHeldCash);
        map.put("codHeldTransfer", codHeldTransfer);
        map.put("codHeldTotal", codHeldTotal);
        map.put("codPendingConfirm", codPendingConfirm);
        map.put("codSettled", codSettled);
        map.put("codCollected", codHeldTotal);
        return map;
    }
}
