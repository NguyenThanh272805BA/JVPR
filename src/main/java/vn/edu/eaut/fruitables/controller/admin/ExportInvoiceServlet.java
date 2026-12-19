package vn.edu.eaut.fruitables.controller.admin;

import com.itextpdf.text.Document;
import com.itextpdf.text.Element;
import com.itextpdf.text.Font;
import com.itextpdf.text.Paragraph;
import com.itextpdf.text.Phrase;
import com.itextpdf.text.pdf.BaseFont;
import com.itextpdf.text.pdf.PdfPCell;
import com.itextpdf.text.pdf.PdfPTable;
import com.itextpdf.text.pdf.PdfWriter;
import vn.edu.eaut.fruitables.util.DBConnectionUtil;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.File;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.text.DecimalFormat;
import java.text.DecimalFormatSymbols;
import java.text.SimpleDateFormat;
import java.sql.Timestamp;
import java.util.Locale;

@WebServlet(urlPatterns = {"/admin/orders/export-invoice"})
public class ExportInvoiceServlet extends HttpServlet {

    private BaseFont loadUnicodeBaseFont(boolean bold) {
        String[] candidates = bold
                ? new String[]{"C:/Windows/Fonts/arialbd.ttf", "C:/Windows/Fonts/tahomabd.ttf", "C:/Windows/Fonts/arial.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"}
                : new String[]{"C:/Windows/Fonts/arial.ttf", "C:/Windows/Fonts/tahoma.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"};
        for (String path : candidates) {
            File f = new File(path);
            if (f.exists() && f.isFile()) {
                try {
                    return BaseFont.createFont(path, BaseFont.IDENTITY_H, BaseFont.EMBEDDED);
                } catch (Exception ignored) {}
            }
        }
        try {
            return BaseFont.createFont(bold ? BaseFont.HELVETICA_BOLD : BaseFont.HELVETICA, BaseFont.CP1252, BaseFont.NOT_EMBEDDED);
        } catch (Exception e) {
            return null;
        }
    }

    private String formatVnd(double amount) {
        DecimalFormatSymbols symbols = new DecimalFormatSymbols(new Locale("vi", "VN"));
        symbols.setGroupingSeparator('.');
        DecimalFormat df = new DecimalFormat("#,##0", symbols);
        return df.format(Math.round(amount)) + " ₫";
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String orderCode = request.getParameter("orderCode");
        if (orderCode == null || orderCode.trim().isEmpty()) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            response.setContentType("text/plain; charset=UTF-8");
            response.getWriter().write("Thiếu mã đơn hàng (orderCode).");
            return;
        }
        orderCode = orderCode.trim();

        try (Connection conn = DBConnectionUtil.getConnection()) {
            String sqlOrder = "SELECT o.*, u.full_name FROM orders o LEFT JOIN users u ON o.user_id = u.id WHERE o.order_code = ?";
            try (PreparedStatement psOrder = conn.prepareStatement(sqlOrder)) {
                psOrder.setString(1, orderCode);
                try (ResultSet rsOrder = psOrder.executeQuery()) {
                    if (!rsOrder.next()) {
                        response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                        response.setContentType("text/plain; charset=UTF-8");
                        response.getWriter().write("Không tìm thấy đơn hàng: " + orderCode);
                        return;
                    }

                    long orderId = rsOrder.getLong("id");
                    String customerName = rsOrder.getString("recipient_name");
                    if (customerName == null || customerName.trim().isEmpty()) {
                        customerName = rsOrder.getString("full_name");
                    }
                    if (customerName == null || customerName.trim().isEmpty()) {
                        customerName = "Khách vãng lai";
                    }
                    double totalAmount = rsOrder.getDouble("total_amount");
                    double shippingFee = rsOrder.getDouble("shipping_fee");
                    double shippingDiscount = rsOrder.getDouble("shipping_discount");
                    double pointsDiscount = rsOrder.getDouble("points_discount");
                    String address = rsOrder.getString("shipping_address");
                    if (address == null || address.trim().isEmpty()) address = "Chưa cập nhật";
                    String phone = rsOrder.getString("phone");
                    if (phone == null || phone.trim().isEmpty()) phone = "Chưa cập nhật";
                    String paymentMethod = rsOrder.getString("payment_method");
                    if (paymentMethod == null || paymentMethod.trim().isEmpty()) paymentMethod = "COD";
                    String paymentStatus = rsOrder.getString("payment_status");
                    Timestamp createdAt = rsOrder.getTimestamp("created_at");
                    String createdStr = createdAt != null ? new SimpleDateFormat("dd/MM/yyyy HH:mm").format(createdAt) : "";

                    String safeFileCode = orderCode.replaceAll("[^a-zA-Z0-9._-]", "_");
                    response.setContentType("application/pdf");
                    response.setHeader("Content-Disposition", "attachment; filename=\"Invoice_" + safeFileCode + ".pdf\"");

                    BaseFont bfRegular = loadUnicodeBaseFont(false);
                    BaseFont bfBold = loadUnicodeBaseFont(true);
                    Font titleFont = bfBold != null ? new Font(bfBold, 16, Font.BOLD) : new Font(Font.FontFamily.HELVETICA, 16, Font.BOLD);
                    Font boldFont = bfBold != null ? new Font(bfBold, 11, Font.BOLD) : new Font(Font.FontFamily.HELVETICA, 11, Font.BOLD);
                    Font normalFont = bfRegular != null ? new Font(bfRegular, 11, Font.NORMAL) : new Font(Font.FontFamily.HELVETICA, 11, Font.NORMAL);

                    Document document = new Document();
                    PdfWriter.getInstance(document, response.getOutputStream());
                    document.open();

                    Paragraph header = new Paragraph("HÓA ĐƠN MUA HÀNG - FRUITABLES", titleFont);
                    header.setAlignment(Element.ALIGN_CENTER);
                    header.setSpacingAfter(6f);
                    document.add(header);

                    Paragraph subHeader = new Paragraph("Nông sản & Hoa quả sạch VietGAP — Đường Trịnh Văn Bô, Nam Từ Liêm, Hà Nội", normalFont);
                    subHeader.setAlignment(Element.ALIGN_CENTER);
                    subHeader.setSpacingAfter(14f);
                    document.add(subHeader);

                    document.add(new Paragraph("Mã đơn hàng: " + orderCode, boldFont));
                    if (!createdStr.isEmpty()) {
                        document.add(new Paragraph("Ngày đặt hàng: " + createdStr, normalFont));
                    }
                    document.add(new Paragraph("Khách hàng: " + customerName, normalFont));
                    document.add(new Paragraph("Số điện thoại: " + phone, normalFont));
                    document.add(new Paragraph("Địa chỉ giao hàng: " + address, normalFont));
                    document.add(new Paragraph("Phương thức thanh toán: " + paymentMethod, normalFont));
                    document.add(new Paragraph(" ", normalFont));

                    PdfPTable table = new PdfPTable(new float[]{4.5f, 1.2f, 2.2f, 2.3f});
                    table.setWidthPercentage(100);
                    String[] cols = {"Sản phẩm", "SL", "Đơn giá", "Thành tiền"};
                    for (String c : cols) {
                        PdfPCell cell = new PdfPCell(new Phrase(c, boldFont));
                        cell.setPadding(6f);
                        table.addCell(cell);
                    }

                    String sqlDetail = "SELECT od.*, COALESCE(p.name, 'Sản phẩm') AS product_name FROM order_details od LEFT JOIN products p ON od.product_id = p.id WHERE od.order_id = ?";
                    double totalTax = 0;
                    double subTotalSum = 0;
                    try (PreparedStatement psDetail = conn.prepareStatement(sqlDetail)) {
                        psDetail.setLong(1, orderId);
                        try (ResultSet rsDetail = psDetail.executeQuery()) {
                            while (rsDetail.next()) {
                                String pName = rsDetail.getString("product_name");
                                if (pName == null || pName.trim().isEmpty()) pName = "Sản phẩm";
                                int qty = rsDetail.getInt("quantity");
                                double price = rsDetail.getDouble("price");
                                double subTotal = rsDetail.getDouble("sub_total");
                                double taxRate = rsDetail.getDouble("tax_rate");

                                totalTax += (subTotal * taxRate) / 100.0;
                                subTotalSum += subTotal;

                                PdfPCell c1 = new PdfPCell(new Phrase(pName, normalFont));
                                c1.setPadding(5f);
                                PdfPCell c2 = new PdfPCell(new Phrase(String.valueOf(qty), normalFont));
                                c2.setHorizontalAlignment(Element.ALIGN_CENTER);
                                c2.setPadding(5f);
                                PdfPCell c3 = new PdfPCell(new Phrase(formatVnd(price), normalFont));
                                c3.setHorizontalAlignment(Element.ALIGN_RIGHT);
                                c3.setPadding(5f);
                                PdfPCell c4 = new PdfPCell(new Phrase(formatVnd(subTotal), normalFont));
                                c4.setHorizontalAlignment(Element.ALIGN_RIGHT);
                                c4.setPadding(5f);

                                table.addCell(c1);
                                table.addCell(c2);
                                table.addCell(c3);
                                table.addCell(c4);
                            }
                        }
                    }

                    document.add(table);
                    document.add(new Paragraph(" ", normalFont));

                    document.add(new Paragraph("Tạm tính tiền hàng: " + formatVnd(subTotalSum), normalFont));
                    document.add(new Paragraph("Tiền thuế VAT: " + formatVnd(totalTax), normalFont));
                    document.add(new Paragraph("Phí vận chuyển: " + formatVnd(shippingFee), normalFont));
                    if (shippingDiscount > 0) {
                        document.add(new Paragraph("Hỗ trợ phí vận chuyển: -" + formatVnd(shippingDiscount), normalFont));
                    }
                    if (pointsDiscount > 0) {
                        document.add(new Paragraph("Giảm giá điểm thưởng: -" + formatVnd(pointsDiscount), normalFont));
                    }

                    Paragraph totalP = new Paragraph("Tổng thanh toán: " + formatVnd(totalAmount), boldFont);
                    totalP.setSpacingBefore(4f);
                    document.add(totalP);

                    String paymentStatusLabel;
                    if ("PAID".equalsIgnoreCase(paymentStatus)) {
                        paymentStatusLabel = "Đã thanh toán";
                    } else if ("REFUNDED".equalsIgnoreCase(paymentStatus)) {
                        paymentStatusLabel = "Đã hoàn tiền";
                    } else {
                        paymentStatusLabel = "Chưa thanh toán";
                    }
                    document.add(new Paragraph("Trạng thái thanh toán: " + paymentStatusLabel, boldFont));

                    document.close();
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
            if (!response.isCommitted()) {
                response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
                response.setContentType("text/plain; charset=UTF-8");
                response.getWriter().write("Lỗi xuất hóa đơn PDF: " + e.getMessage());
            }
        }
    }
}
