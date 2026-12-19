package vn.edu.eaut.fruitables.service.impl;

import com.google.gson.Gson;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import vn.edu.eaut.fruitables.model.dto.ReviewAnalysisDTO;
import vn.edu.eaut.fruitables.model.entity.ProductModel;
import vn.edu.eaut.fruitables.service.IGeminiService;
import vn.edu.eaut.fruitables.service.IProductService;
import vn.edu.eaut.fruitables.util.GeminiConfigUtil;

import vn.edu.eaut.fruitables.util.AICircuitBreaker;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

public class GeminiServiceImpl implements IGeminiService {

    private static final HttpClient SHARED_HTTP_CLIENT = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(6))
            .build();

    private final HttpClient httpClient;
    private final Gson gson;
    private final IProductService productService;

    // LRU Cache có giới hạn tối đa 500 câu hỏi và TTL 12 giờ, chống rò rỉ bộ nhớ (Memory Leak) và chống tràn token
    private static final int MAX_CACHE_SIZE = 500;
    private static final long CACHE_TTL_MS = 12 * 60 * 60 * 1000L; // 12 giờ
    private static final Map<String, CachedResponse> RESPONSE_CACHE = Collections.synchronizedMap(
            new LinkedHashMap<String, CachedResponse>(128, 0.75f, true) {
                @Override
                protected boolean removeEldestEntry(Map.Entry<String, CachedResponse> eldest) {
                    return size() > MAX_CACHE_SIZE;
                }
            }
    );

    // Cache riêng cho các tác vụ GeminiService-Product (Mô tả, Bài viết, FAQ, Specs, Review, Inventory) để tiết kiệm 70-80% token
    private static final Map<String, CachedResponse> PRODUCT_AI_CACHE = Collections.synchronizedMap(
            new LinkedHashMap<String, CachedResponse>(256, 0.75f, true) {
                @Override
                protected boolean removeEldestEntry(Map.Entry<String, CachedResponse> eldest) {
                    return size() > MAX_CACHE_SIZE;
                }
            }
    );

    // Khóa chống gọi trùng lặp đồng thời (In-flight Deduplication) cho cùng 1 prompt
    private static final ConcurrentHashMap<String, Object> IN_FLIGHT_LOCKS = new ConcurrentHashMap<>();

    // Cooldown tạm thời theo từng model khi gặp lỗi 503/429/404/Timeout (5 phút cho 503/timeout, 30 phút cho 404)
    private static final long MODEL_COOLDOWN_MS = 5 * 60 * 1000L;
    private static final long MODEL_NOT_FOUND_COOLDOWN_MS = 30 * 60 * 1000L;
    private static final int MAX_ATTEMPTS_PER_REQUEST = 2;
    private static final Map<String, Long> MODEL_COOLDOWN_UNTIL = new ConcurrentHashMap<>();

    // Cache danh mục sản phẩm tóm tắt để không phải query DB liên tục
    private static String cachedCompactCatalog = "";
    private static long catalogLastUpdated = 0;
    private static final long CATALOG_REFRESH_INTERVAL = 15 * 60 * 1000L; // 15 phút

    private static class CachedResponse {
        final String text;
        final long timestamp;

        CachedResponse(String text) {
            this.text = text;
            this.timestamp = System.currentTimeMillis();
        }

        boolean isExpired() {
            return System.currentTimeMillis() - timestamp > CACHE_TTL_MS;
        }
    }

    public GeminiServiceImpl() {
        this.httpClient = SHARED_HTTP_CLIENT;
        this.gson = new Gson();
        this.productService = new ProductServiceImpl();
    }

    @Override
    public String askProductAssistant(String userMessage, List<Map<String, String>> conversationHistory) {
        if (userMessage == null || userMessage.trim().isEmpty()) {
            return "Xin chào! Fruitables có thể tư vấn chọn hoa quả, giải đáp cách bảo quản hoặc gợi ý công thức món ngon gì cho bạn hôm nay ạ? 🍎🥑";
        }

        String trimmedQuery = userMessage.trim();
        String normalizedKey = normalizeForCache(trimmedQuery);

        // 1. Kiểm tra In-Memory Cache (Nếu không có context lịch sử riêng biệt)
        boolean hasHistory = (conversationHistory != null && !conversationHistory.isEmpty());
        if (!hasHistory && normalizedKey.length() > 5) {
            CachedResponse cached = RESPONSE_CACHE.get(normalizedKey);
            if (cached != null && !cached.isExpired()) {
                return cached.text;
            }
        }

        // 1.5. Kiểm tra Circuit Breaker (Bộ ngắt mạch bảo vệ hệ thống)
        if (!AICircuitBreaker.getInstance().allowRequest()) {
            System.out.println("[GeminiService] Circuit Breaker đang OPEN (Ngắt mạch). Bỏ qua gọi Google API để bảo vệ hệ thống.");
            return "Dạ hiện tại Trợ lý AI đang tiếp nhận lượng lớn người dùng cùng lúc 🍎. Để phục vụ bạn tức thì, bạn có thể bấm vào các gợi ý nhanh bên dưới (Mặt hàng giảm giá, Mẹo bảo quản, Tra cứu đơn hàng) hoặc chuyển sang Live Chat để nhân viên CSKH hỗ trợ ngay nhé!";
        }

        // 2. Lấy hoặc làm mới mini-catalog tóm tắt (Compact Context ~120 tokens)
        String compactCatalog = getCompactCatalog();

        // 3. Xây dựng System Instruction siêu súc tích
        String systemInstructionText = """
                Bạn là Trợ lý Tư vấn Sản phẩm & Chuyên gia Dinh dưỡng của cửa hàng hoa quả tươi Fruitables.
                Danh mục hoa quả hiện có tại cửa hàng Fruitables:
                """ + compactCatalog + """

                Nhiệm vụ:
                1. Tư vấn chọn hoa quả theo nhu cầu (sức khỏe, ăn kiêng, tiểu đường, biếu tặng, giải nhiệt...). Ưu tiên gợi ý các sản phẩm trong danh mục trên.
                2. Hướng dẫn cách bảo quản hoa quả tươi lâu (nhiệt độ mát, nhiệt độ phòng, ủ chín, mẹo giữ tươi...).
                3. Gợi ý công thức nước ép, sinh tố detox thanh mát từ các loại quả có sẵn.
                4. Hướng dẫn tra cứu đơn hàng: Nhắc khách nhập Số điện thoại vào chat để hệ thống kiểm tra tiến độ ngay.

                QUY TẮC BẮT BUỘC KHI KHÁCH HÀNG MUỐN MUA HÀNG (ĐẶC BIỆT QUAN TRỌNG):
                - TUYỆT ĐỐI KHÔNG xin thông tin cá nhân của khách (KHÔNG hỏi số điện thoại, KHÔNG hỏi địa chỉ nhận hàng, KHÔNG xin tên hay thông tin giao hàng).
                - Khi khách thể hiện ý định muốn mua (ví dụ: 'có', 'mua', 'muốn mua', 'đặt hàng', 'cho 1kg', 'lấy hộp này', 'ok', 'được', 'mua thế nào', 'tôi muốn lấy',...):
                  Hãy lập tức gửi TRỰC TIẾP liên kết sản phẩm dạng markdown để khách bấm vào đặt mua ngay trên website:
                  Cú pháp: [👉 Đặt mua ngay Tên Sản Phẩm](/product-detail?id=ID)
                  Ví dụ: "Tuyệt vời quá ạ! 🍊 Bạn hãy bấm vào liên kết bên dưới để xem chi tiết và đặt mua ngay trên website nhé:
                  [👉 Đặt mua ngay Cam Sành Hàm Yên Mọng Nước](/product-detail?id=3)
                  Fruitables cam kết trái cây luôn tươi mới và giao nhanh tận nơi ạ! 🌿"
                - Nếu khách muốn tham khảo thêm các loại quả khác:
                  Gửi link: [👉 Khám phá tất cả sản phẩm tại Cửa Hàng](/shop)
                - Bất cứ khi nào nhắc đến một sản phẩm cụ thể có trong danh mục, luôn tạo link dạng [Tên Sản Phẩm](/product-detail?id=ID).

                Quy tắc trả lời chung:
                - Ngắn gọn, súc tích (dưới 120 từ), chia gạch đầu dòng rõ ràng, dễ đọc trên di động.
                - Giọng điệu thân thiện, nhiệt tình, sử dụng biểu tượng cảm xúc hoa quả tươi mát (🍎, 🥑, 🍇, 🍊).
                - Tuyệt đối từ chối lịch sự nếu khách hỏi các chủ đề không liên quan đến hoa quả, thực phẩm hoặc cửa hàng.
                """;

        try {
            JsonObject root = new JsonObject();

            // Thêm System Instruction
            JsonObject sysInstruction = new JsonObject();
            JsonArray sysParts = new JsonArray();
            JsonObject sysPart = new JsonObject();
            sysPart.addProperty("text", systemInstructionText);
            sysParts.add(sysPart);
            sysInstruction.add("parts", sysParts);
            root.add("system_instruction", sysInstruction);

            // Thêm Nội dung trò chuyện (Giới hạn tối đa 2 vòng hội thoại gần nhất để tiết kiệm token)
            JsonArray contents = new JsonArray();
            if (conversationHistory != null) {
                int start = Math.max(0, conversationHistory.size() - 4); // tối đa 2 lượt hỏi-đáp
                for (int i = start; i < conversationHistory.size(); i++) {
                    Map<String, String> item = conversationHistory.get(i);
                    String role = "user".equalsIgnoreCase(item.get("role")) ? "user" : "model";
                    String text = item.get("text");
                    if (text != null && !text.trim().isEmpty()) {
                        JsonObject c = new JsonObject();
                        c.addProperty("role", role);
                        JsonArray parts = new JsonArray();
                        JsonObject p = new JsonObject();
                        p.addProperty("text", text.trim());
                        parts.add(p);
                        c.add("parts", parts);
                        contents.add(c);
                    }
                }
            }

            // Tin nhắn hiện tại của user
            JsonObject currentMsg = new JsonObject();
            currentMsg.addProperty("role", "user");
            JsonArray currentParts = new JsonArray();
            JsonObject currentPart = new JsonObject();
            currentPart.addProperty("text", trimmedQuery);
            currentParts.add(currentPart);
            currentMsg.add("parts", currentParts);
            contents.add(currentMsg);

            root.add("contents", contents);

            // Cấu hình sinh câu trả lời (Giới hạn maxOutputTokens = 450 cho chat ngắn dưới 120 từ để chống tràn token)
            JsonObject genConfig = new JsonObject();
            genConfig.addProperty("maxOutputTokens", Math.min(450, GeminiConfigUtil.getMaxOutputTokens()));
            genConfig.addProperty("temperature", GeminiConfigUtil.getTemperature());
            root.add("generationConfig", genConfig);

            // 4. Gửi HTTP POST tới Gemini REST API (tự động fallback model khi 503/quá tải)
            String requestBody = gson.toJson(root);
            String responseBody = sendGeminiPostWithFallback(requestBody, 8, "GeminiService");
            if (responseBody != null) {
                String aiText = parseGeminiText(responseBody);
                if (aiText != null && !aiText.trim().isEmpty()) {
                    // Lưu vào cache nếu không có lịch sử hội thoại
                    if (!hasHistory && normalizedKey.length() > 5) {
                        RESPONSE_CACHE.put(normalizedKey, new CachedResponse(aiText));
                    }
                    return aiText;
                }
            }
        } catch (Exception e) {
            System.err.println("[GeminiService] Call failed: " + e.getMessage());
        }

        // Fallback khi gặp lỗi kết nối hoặc rate limit
        return "Dạ hiện tại em đang bận xử lý nhiều yêu cầu một chút 🍎. Bạn có thể bấm vào các nút gợi ý nhanh ở trên như **Mặt hàng đang giảm giá**, **Sản phẩm bán chạy** hoặc thử gửi lại câu hỏi sau vài giây nhé!";
    }

    /**
     * Gửi HTTP POST tới Gemini REST API với cơ chế:
     * 1. Xoay vòng API Key (Multi-Key Pool) và tạm ngưng key bị 429 Quota Exceeded.
     * 2. Bỏ qua hoàn toàn các model đang trong thời gian Cooldown (như gemini-3.8-flash khi bị 503/Timeout),
     *    tuyệt đối KHÔNG gọi lại model vừa lỗi để tránh treo thread và spam log timeout.
     * 3. Giới hạn tối đa 2 lần thử model trên mỗi request để phản hồi nhanh (Fast-Fallback).
     */
    private String sendGeminiPostWithFallback(String requestBody, int perAttemptTimeoutSec, String logPrefix) {
        if (!AICircuitBreaker.getInstance().allowRequest()) {
            return null;
        }

        List<String> candidates = GeminiConfigUtil.getCandidateModels();
        long now = System.currentTimeMillis();
        int lastStatus = 503;
        String lastError = "All Gemini models unavailable";

        // Chỉ lấy các model KHÔNG nằm trong cooldown
        List<String> orderedAttempts = new ArrayList<>();
        String earliestRecoveringModel = null;
        long earliestCooldownUntil = Long.MAX_VALUE;

        for (String m : candidates) {
            Long until = MODEL_COOLDOWN_UNTIL.get(m);
            if (until != null && until > now) {
                if (until < earliestCooldownUntil) {
                    earliestCooldownUntil = until;
                    earliestRecoveringModel = m;
                }
            } else {
                orderedAttempts.add(m);
            }
        }

        // Nếu toàn bộ model đều đang trong cooldown, chỉ thử đúng 1 model sắp hết cooldown sớm nhất
        if (orderedAttempts.isEmpty() && earliestRecoveringModel != null) {
            orderedAttempts.add(earliestRecoveringModel);
        }

        int attemptTimeout = Math.max(5, Math.min(perAttemptTimeoutSec, 12));
        int attemptsMade = 0;

        for (String modelName : orderedAttempts) {
            if (attemptsMade >= MAX_ATTEMPTS_PER_REQUEST) {
                break;
            }
            attemptsMade++;

            String activeKey = GeminiConfigUtil.getApiKey();
            if (activeKey == null || activeKey.trim().isEmpty()) {
                return null;
            }

            try {
                HttpRequest request = HttpRequest.newBuilder()
                        .uri(URI.create(GeminiConfigUtil.getApiUrl(modelName, activeKey)))
                        .header("Content-Type", "application/json; charset=UTF-8")
                        .timeout(Duration.ofSeconds(attemptTimeout))
                        .POST(HttpRequest.BodyPublishers.ofString(requestBody, StandardCharsets.UTF_8))
                        .build();

                HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
                int status = response.statusCode();
                if (status == 200) {
                    MODEL_COOLDOWN_UNTIL.remove(modelName);
                    GeminiConfigUtil.clearKeyCooldown(activeKey);
                    AICircuitBreaker.getInstance().recordSuccess();
                    return response.body();
                }

                lastStatus = status;
                lastError = "HTTP " + status;

                if (status == 429 || status == 403) {
                    // Key hiện tại bị chạm giới hạn token/quota -> Đưa key vào cooldown để xoay sang key tiếp theo
                    GeminiConfigUtil.markKeyCooldown(activeKey, 60 * 1000L);
                    MODEL_COOLDOWN_UNTIL.put(modelName, System.currentTimeMillis() + 60 * 1000L);
                    continue;
                }

                if (status == 404) {
                    // Model không tồn tại hoặc chưa mở cho key này -> Cooldown 30 phút để không gọi lại
                    MODEL_COOLDOWN_UNTIL.put(modelName, System.currentTimeMillis() + MODEL_NOT_FOUND_COOLDOWN_MS);
                    continue;
                }

                if (status == 503 || status >= 500) {
                    // Model quá tải (503) -> Cooldown 5 phút
                    MODEL_COOLDOWN_UNTIL.put(modelName, System.currentTimeMillis() + MODEL_COOLDOWN_MS);
                    continue;
                }
                break;
            } catch (Exception e) {
                lastStatus = 503;
                lastError = e.getMessage() != null ? e.getMessage() : "request timed out";
                // Đưa model bị timeout vào cooldown 5 phút để các request sau bỏ qua ngay tức thì
                MODEL_COOLDOWN_UNTIL.put(modelName, System.currentTimeMillis() + MODEL_COOLDOWN_MS);
            }
        }

        AICircuitBreaker.getInstance().recordFailure(lastStatus, lastError);
        return null;
    }

    private String parseGeminiText(String jsonResponse) {
        try {
            JsonObject obj = gson.fromJson(jsonResponse, JsonObject.class);
            if (obj.has("candidates")) {
                JsonArray candidates = obj.getAsJsonArray("candidates");
                if (candidates.size() > 0) {
                    JsonObject firstCandidate = candidates.get(0).getAsJsonObject();
                    if (firstCandidate.has("content")) {
                        JsonObject content = firstCandidate.getAsJsonObject("content");
                        if (content.has("parts")) {
                            JsonArray parts = content.getAsJsonArray("parts");
                            for (JsonElement p : parts) {
                                JsonObject partObj = p.getAsJsonObject();
                                if (partObj.has("text")) {
                                    return partObj.get("text").getAsString();
                                }
                            }
                        }
                    }
                }
            }
        } catch (Exception e) {
            System.err.println("[GeminiService] Parse error: " + e.getMessage());
        }
        return null;
    }

    private String getCompactCatalog() {
        long now = System.currentTimeMillis();
        if (cachedCompactCatalog != null && !cachedCompactCatalog.isEmpty() && (now - catalogLastUpdated < CATALOG_REFRESH_INTERVAL)) {
            return cachedCompactCatalog;
        }

        try {
            List<ProductModel> products = productService.findTopProducts(20);
            if (products == null || products.isEmpty()) {
                products = productService.findAll();
            }

            if (products != null && !products.isEmpty()) {
                StringBuilder sb = new StringBuilder();
                int count = 0;
                for (ProductModel p : products) {
                    if (p.getStatus() != null && !p.getStatus()) continue;
                    if (count >= 18) break;

                    String name = p.getName();
                    double price = (p.getDiscountPrice() != null && p.getDiscountPrice() > 0) ? p.getDiscountPrice() : (p.getPrice() != null ? p.getPrice() : 0);
                    String priceStr = String.format("%,.0fđ", price);
                    String storage = "COLD_CHAIN".equalsIgnoreCase(p.getStorageType()) ? " (Tủ mát)" : "";

                    sb.append("[ID:").append(p.getId()).append(" - ").append(name).append(": ").append(priceStr).append(storage).append(" -> Link: /product-detail?id=").append(p.getId()).append("] ");
                    count++;
                }
                cachedCompactCatalog = sb.toString().trim();
                catalogLastUpdated = now;
                return cachedCompactCatalog;
            }
        } catch (Exception e) {
            System.err.println("[GeminiService] Failed to load catalog: " + e.getMessage());
        }

        return "[ID:1 - Táo Envy New Zealand Size L: 165,000đ (Tủ mát) -> Link: /product-detail?id=1] [ID:3 - Cam Sành Hàm Yên Mọng Nước: 45,000đ -> Link: /product-detail?id=3] [ID:2 - Nho Đen Không Hạt Mỹ: 199,000đ (Tủ mát) -> Link: /product-detail?id=2]";
    }

    private String normalizeForCache(String query) {
        if (query == null) return "";
        return query.trim().toLowerCase()
                .replaceAll("[?,.!;:\"'()]", "")
                .replaceAll("\\s+", " ");
    }

    @Override
    public String generateExecutiveAnalysis(String systemRole, String contextData, String userQuery) {
        String rolePrompt = (systemRole != null && !systemRole.trim().isEmpty())
                ? systemRole
                : "Bạn là Chuyên gia Cố vấn Kinh doanh & Phân tích Dữ liệu cao cấp (Chief Business Intelligence Analyst) của hệ thống siêu thị hoa quả tươi Fruitables.";

        String systemInstructionText = rolePrompt + """
                
                Nhiệm vụ của bạn:
                - Phân tích số liệu kinh doanh thực tế từ hệ thống (Doanh thu, Chi phí vốn, Lợi nhuận gộp, Tỷ suất lợi nhuận, Đơn hàng, Tồn kho, Phân phối danh mục, Hiệu suất giao hàng).
                - Phát hiện các điểm nghẽn, cảnh báo rủi ro (hoa quả sắp hết hàng, đơn hủy/giao thất bại, mặt hàng ứ đọng...).
                - Đưa ra các khuyến nghị hành động chiến lược cụ thể, thực tế (chiến dịch khuyến mãi, bổ sung nhập kho, tối ưu giá bán, thúc đẩy bán chéo hoa quả tươi...).
                - Trình bày dạng Markdown chuyên nghiệp: dùng tiêu đề rõ ràng (h3, h4), gạch đầu dòng, highlight các con số quan trọng, sử dụng emoji phù hợp (📈, 💰, ⚠️, 🚀, 💡).
                - Phản hồi bằng Tiếng Việt, văn phong súc tích, sắc bén, mang tính quyết định điều hành cao, đi thẳng vào trọng tâm số liệu.
                """;

        String userPrompt = "DỮ LIỆU HOẠT ĐỘNG KINH DOANH HIỆN TẠI TỪ HỆ THỐNG:\n"
                + contextData
                + "\n\nYÊU CẦU PHÂN TÍCH CỦA QUẢN TRỊ VIÊN:\n"
                + (userQuery != null && !userQuery.trim().isEmpty() ? userQuery : "Hãy lập báo cáo tóm tắt tình hình tài chính - kinh doanh toàn diện, chỉ ra các cảnh báo rủi ro về tồn kho/đơn hàng và đề xuất 3-5 giải pháp thúc đẩy doanh số ngay trong tuần này.");

        try {
            JsonObject root = new JsonObject();

            JsonObject sysInstruction = new JsonObject();
            JsonArray sysParts = new JsonArray();
            JsonObject sysPart = new JsonObject();
            sysPart.addProperty("text", systemInstructionText);
            sysParts.add(sysPart);
            sysInstruction.add("parts", sysParts);
            root.add("system_instruction", sysInstruction);

            JsonArray contents = new JsonArray();
            JsonObject currentMsg = new JsonObject();
            currentMsg.addProperty("role", "user");
            JsonArray currentParts = new JsonArray();
            JsonObject currentPart = new JsonObject();
            currentPart.addProperty("text", userPrompt);
            currentParts.add(currentPart);
            currentMsg.add("parts", currentParts);
            contents.add(currentMsg);
            root.add("contents", contents);

            JsonObject genConfig = new JsonObject();
            genConfig.addProperty("maxOutputTokens", 1500);
            genConfig.addProperty("temperature", 0.4);
            root.add("generationConfig", genConfig);

            String requestBody = gson.toJson(root);
            String responseBody = sendGeminiPostWithFallback(requestBody, 15, "GeminiService-Executive");
            if (responseBody != null) {
                String aiText = parseGeminiText(responseBody);
                if (aiText != null && !aiText.trim().isEmpty()) {
                    return aiText;
                }
            }
        } catch (Exception e) {
            System.err.println("[GeminiService-Executive] Exception: " + e.getMessage());
        }

        return buildFallbackExecutiveSummary(contextData);
    }

    private String buildFallbackExecutiveSummary(String contextData) {
        StringBuilder sb = new StringBuilder();
        sb.append("### 📊 Tóm tắt Vận hành Hệ thống (Chế độ Phân tích Dự phòng)\n\n");
        sb.append("⚠️ *Các model Gemini từ xa đang quá tải lưu lượng tạm thời, hệ thống tự động tổng hợp nhanh từ dữ liệu thực tế hiện tại:*\n\n");
        if (contextData != null && !contextData.trim().isEmpty()) {
            String[] lines = contextData.split("\\r?\\n");
            int added = 0;
            for (String line : lines) {
                String clean = line.trim();
                if (!clean.isEmpty()) {
                    sb.append("- ").append(clean).append("\n");
                    added++;
                    if (added >= 10) break;
                }
            }
        } else {
            sb.append("- Hệ thống bán hàng và đối soát đơn hàng vẫn đang hoạt động ổn định.\n");
        }
        sb.append("\n💡 **Khuyến nghị nhanh:** Ưu tiên kiểm tra các lô hàng cận hạn tại **Xả kho AI** (`/admin/inventory-agent`), xử lý đơn `PENDING` và đối soát các khoản COD Shipper tại `/admin/delivery-failures`.");
        return sb.toString();
    }

    @Override
    public String generateProductShortDescription(String productName, String categoryName, String toneStyle) {
        String systemInstructionText = """
                Bạn là chuyên gia cố vấn tiếp thị sản phẩm của siêu thị thực phẩm và hoa quả Fruitables.
                Nhiệm vụ của bạn là viết một đoạn mô tả ngắn (khoảng 35 đến 55 từ) cho sản phẩm mới. Đoạn mô tả này được dùng để hiển thị trên danh sách sản phẩm và thẻ giới thiệu nhanh.

                Quy tắc bắt buộc:
                1. Nêu bật nguồn gốc, hương vị đặc trưng, độ tươi ngon hoặc giá trị dinh dưỡng của loại quả này.
                2. Văn phong phù hợp với phong cách được yêu cầu.
                3. TUYỆT ĐỐI KHÔNG sử dụng ký tự biểu tượng cảm xúc (emoji) hoặc ký tự icon trong nội dung.
                4. Trả về đoạn văn bản thuần túy tiếng Việt, không để trong dấu ngoặc kép, không thêm lời chào hay chú thích.
                """;

        String userPrompt = "Tên sản phẩm: " + (productName != null ? productName : "")
                + "\nDanh mục: " + (categoryName != null ? categoryName : "Trái cây tươi")
                + "\nPhong cách: " + (toneStyle != null && !toneStyle.trim().isEmpty() ? toneStyle : "Hấp dẫn, kích thích vị giác và nêu bật sự tươi ngon");

        String result = executeGeminiRequest(systemInstructionText, userPrompt, 180, 0.5, 8);
        if (result != null && !result.trim().isEmpty()) {
            return result.trim().replaceAll("^\"|\"$", "");
        }
        return "Sản phẩm tươi ngon thượng hạng, được tuyển chọn nghiêm ngặt theo tiêu chuẩn an toàn, giữ trọn hương vị tự nhiên và giá trị dinh dưỡng quý giá.";
    }

    @Override
    public String generateProductArticle(String productName, String categoryName, String templateType, String toneStyle) {
        String templateGuideline;
        if ("HEALTHY".equalsIgnoreCase(templateType)) {
            templateGuideline = """
                    Mẫu bài viết: Dinh dưỡng & Chăm sóc sức khỏe.
                    Cấu trúc HTML bắt buộc:
                    - <h2>Nguồn gốc và Tiêu chuẩn Dinh dưỡng</h2>
                    - <h3>Hàm lượng Vitamin và Khoáng chất nổi bật</h3> (dùng danh sách <ul><li><strong>Thành phần:</strong> Công dụng...</li></ul>)
                    - <h3>Lợi ích cho Sức khỏe, Vóc dáng và Làn da</h3>
                    - <h3>Gợi ý Thưởng thức & Thực đơn Detox Thanh lọc</h3>
                    - <blockquote>Cam kết từ Fruitables: Trái cây sạch, nguồn gốc rõ ràng, giữ trọn vi chất tự nhiên.</blockquote>
                    """;
        } else if ("GIFT".equalsIgnoreCase(templateType)) {
            templateGuideline = """
                    Mẫu bài viết: Giỏ quà biếu sang trọng.
                    Cấu trúc HTML bắt buộc:
                    - <h2>Trái cây Tuyển chọn Thượng hạng</h2>
                    - <h3>Tiêu chuẩn Chọn lọc Ngoại hình và Chất lượng</h3>
                    - <h3>Ý nghĩa Tặng phẩm và Lời chúc Bình an, Sung túc</h3>
                    - <h3>Quy cách Đóng gói và Bảo quản</h3>
                    - <blockquote>Fruitables cam kết: Từng quả được kiểm tra thủ công kỹ lưỡng, đóng gói trang nhã, hoàn hảo cho mọi dịp biếu tặng.</blockquote>
                    """;
        } else {
            // Chuẩn bán lẻ cao cấp
            templateGuideline = """
                    Mẫu bài viết: Chuẩn bán lẻ cao cấp.
                    Cấu trúc HTML bắt buộc:
                    - <h2>Giới thiệu Xuất xứ và Giống quả</h2>
                    - <h3>Đặc điểm Hương vị và Trải nghiệm Thưởng thức</h3>
                    - <h3>Giá trị Dinh dưỡng đối với Sức khỏe</h3> (dùng danh sách <ul><li><strong>Dưỡng chất:</strong> Lợi ích...</li></ul>)
                    - <h3>Mẹo Bảo quản tại Nhà giúp Quả luôn Tươi ngon</h3>
                    - <blockquote>Cam kết từ Fruitables: Hàng loại một tươi mới mỗi ngày, bao đổi trả trong 24 giờ nếu không đạt chất lượng.</blockquote>
                    """;
        }

        String systemInstructionText = """
                Bạn là biên tập viên nội dung cao cấp chuyên về nông sản và hoa quả tươi tại Fruitables.
                Nhiệm vụ của bạn là soạn thảo một bài viết giới thiệu chi tiết, hấp dẫn và chuyên nghiệp cho sản phẩm.

                """ + templateGuideline + """

                Quy tắc định dạng HTML nghiêm ngặt:
                1. Trả về DUY NHẤT MÃ HTML THUẦN TÚY với các thẻ ngữ nghĩa: <h2>, <h3>, <p>, <ul>, <li>, <strong>, <blockquote>.
                2. TUYỆT ĐỐI KHÔNG bọc trong khối markdown ```html ... ```.
                3. TUYỆT ĐỐI KHÔNG sử dụng ký tự biểu tượng cảm xúc (emoji) hay icon trong toàn bộ bài viết.
                4. Câu từ tiếng Việt trau chuốt, mạch lạc, hấp dẫn, độ dài vừa phải (khoảng 350 đến 550 từ).
                """;

        String userPrompt = "Tên sản phẩm: " + (productName != null ? productName : "")
                + "\nDanh mục: " + (categoryName != null ? categoryName : "Trái cây tươi")
                + "\nGiọng văn mong muốn: " + (toneStyle != null && !toneStyle.trim().isEmpty() ? toneStyle : "Chuyên nghiệp, kích thích vị giác và uy tín");

        String result = executeGeminiRequest(systemInstructionText, userPrompt, 950, 0.45, 11);
        if (result != null && !result.trim().isEmpty()) {
            return cleanHtmlOutput(result);
        }

        return "<h2>Giới thiệu sản phẩm " + (productName != null ? productName : "") + "</h2>"
                + "<p>Sản phẩm tươi ngon được Fruitables tuyển chọn kỹ càng từ những nông trại đạt chuẩn an toàn thực phẩm.</p>"
                + "<h3>Đặc điểm nổi bật</h3>"
                + "<ul><li><strong>Chất lượng:</strong> Trái cây tươi mới, độ ngọt tự nhiên.</li><li><strong>Bảo quản:</strong> Khuyên dùng trong ngăn mát tủ lạnh.</li></ul>"
                + "<blockquote>Fruitables cam kết đem đến nguồn thực phẩm an toàn và chất lượng nhất cho gia đình bạn.</blockquote>";
    }

    @Override
    public String generateProductFaq(String productName, String categoryName) {
        String systemInstructionText = """
                Bạn là chuyên gia chăm sóc khách hàng tại Fruitables.
                Nhiệm vụ của bạn là soạn thảo 2 đến 3 câu hỏi thường gặp (FAQ) kèm câu trả lời ngắn gọn, thực tế cho sản phẩm trái cây/thực phẩm được cung cấp.

                Quy tắc:
                1. Trả về định dạng HTML chuẩn:
                   <h3>Câu hỏi thường gặp</h3>
                   <p><strong>Hỏi:</strong> ...?</p>
                   <p><strong>Trả lời:</strong> ...</p>
                2. Nội dung tập trung vào cách bảo quản, độ ngọt/giòn hoặc đối tượng sử dụng (trẻ nhỏ, người lớn tuổi, phụ nữ mang thai).
                3. TUYỆT ĐỐI KHÔNG sử dụng ký tự emoji hoặc icon.
                4. TUYỆT ĐỐI KHÔNG bọc trong khối code markdown ```html.
                """;

        String userPrompt = "Tên sản phẩm: " + (productName != null ? productName : "")
                + "\nDanh mục: " + (categoryName != null ? categoryName : "Trái cây tươi");

        String result = executeGeminiRequest(systemInstructionText, userPrompt, 450, 0.45, 9);
        if (result != null && !result.trim().isEmpty()) {
            return cleanHtmlOutput(result);
        }

        return "<h3>Câu hỏi thường gặp</h3>"
                + "<p><strong>Hỏi:</strong> Sản phẩm có thể bảo quản được trong bao lâu?</p>"
                + "<p><strong>Trả lời:</strong> Trong điều kiện ngăn mát tủ lạnh từ 3 đến 7 độ C, sản phẩm giữ được độ tươi ngon tốt nhất từ 5 đến 7 ngày.</p>";
    }

    @Override
    public String suggestProductSpecs(String productName, String categoryName) {
        String systemInstructionText = """
                Dựa vào tên sản phẩm và danh mục hoa quả, hãy ước lượng trọng lượng đóng gói thông thường (weightGram, đơn vị gram, là số nguyên dương như 500, 1000, 2000...) và quy cách bảo quản tối ưu (storageType, chỉ chọn 1 trong 3 giá trị: NORMAL, COLD_CHAIN, FRAGILE_GIFT).
                Quy tắc chọn storageType:
                - COLD_CHAIN: quả mềm, nhạy cảm nhiệt độ, cần tủ mát (dâu tây, nho, cherry, việt quất, kiwi, mận nhập, quả mọng).
                - FRAGILE_GIFT: giỏ quà biếu, hộp quà cao cấp, trái cây định hình dễ dập nát.
                - NORMAL: quả vỏ dày để nhiệt độ phòng (cam sành, bưởi, dưa hấu, dừa, chuối, dưa lưới, xoài xanh...).

                Trả về DUY NHẤT một chuỗi JSON hợp lệ không bọc markdown, định dạng:
                {"weightGram": 500, "storageType": "COLD_CHAIN"}
                """;

        String userPrompt = "Tên sản phẩm: " + (productName != null ? productName : "")
                + "\nDanh mục: " + (categoryName != null ? categoryName : "Trái cây tươi");

        String result = executeGeminiRequest(systemInstructionText, userPrompt, 80, 0.2, 6);
        if (result != null && !result.trim().isEmpty()) {
            String jsonClean = cleanHtmlOutput(result).replaceAll("^```json|```$", "").trim();
            try {
                JsonObject parsed = gson.fromJson(jsonClean, JsonObject.class);
                if (parsed.has("weightGram") && parsed.has("storageType")) {
                    return jsonClean;
                }
            } catch (Exception ignored) {}
        }

        return "{\"weightGram\": 500, \"storageType\": \"NORMAL\"}";
    }

    private String executeGeminiRequest(String systemInstructionText, String userPrompt, int maxTokens, double temperature, int timeoutSeconds) {
        String cacheKey = (systemInstructionText != null ? systemInstructionText.length() : 0)
                + "|" + maxTokens + "|" + (userPrompt != null ? userPrompt.trim() : "");

        // 1. Kiểm tra Cache của GeminiService-Product để tiết kiệm token tuyệt đối cho các yêu cầu trùng lặp
        CachedResponse cached = PRODUCT_AI_CACHE.get(cacheKey);
        if (cached != null && !cached.isExpired()) {
            return cached.text;
        }

        // 2. Chống gọi trùng lặp đồng thời (In-flight deduplication khi bấm đúp hoặc nhiều luồng gọi cùng lúc)
        Object lock = IN_FLIGHT_LOCKS.computeIfAbsent(cacheKey, k -> new Object());
        synchronized (lock) {
            try {
                CachedResponse doubleCheck = PRODUCT_AI_CACHE.get(cacheKey);
                if (doubleCheck != null && !doubleCheck.isExpired()) {
                    return doubleCheck.text;
                }

                JsonObject root = new JsonObject();

                JsonObject sysInstruction = new JsonObject();
                JsonArray sysParts = new JsonArray();
                JsonObject sysPart = new JsonObject();
                sysPart.addProperty("text", systemInstructionText);
                sysParts.add(sysPart);
                sysInstruction.add("parts", sysParts);
                root.add("system_instruction", sysInstruction);

                JsonArray contents = new JsonArray();
                JsonObject currentMsg = new JsonObject();
                currentMsg.addProperty("role", "user");
                JsonArray currentParts = new JsonArray();
                JsonObject currentPart = new JsonObject();
                currentPart.addProperty("text", userPrompt);
                currentParts.add(currentPart);
                currentMsg.add("parts", currentParts);
                contents.add(currentMsg);
                root.add("contents", contents);

                JsonObject genConfig = new JsonObject();
                genConfig.addProperty("maxOutputTokens", maxTokens);
                genConfig.addProperty("temperature", temperature);
                root.add("generationConfig", genConfig);

                String requestBody = gson.toJson(root);
                String responseBody = sendGeminiPostWithFallback(requestBody, timeoutSeconds, "GeminiService-Product");
                if (responseBody != null) {
                    String parsedText = parseGeminiText(responseBody);
                    if (parsedText != null && !parsedText.trim().isEmpty()) {
                        PRODUCT_AI_CACHE.put(cacheKey, new CachedResponse(parsedText));
                        return parsedText;
                    }
                }
            } catch (Exception e) {
                System.err.println("[GeminiService-Product] Exception: " + e.getMessage());
            } finally {
                IN_FLIGHT_LOCKS.remove(cacheKey, lock);
            }
        }
        return null;
    }

    private String cleanHtmlOutput(String rawText) {
        if (rawText == null) return "";
        String cleaned = rawText.trim();
        if (cleaned.startsWith("```html")) {
            cleaned = cleaned.substring(7);
        } else if (cleaned.startsWith("```")) {
            cleaned = cleaned.substring(3);
        }
        if (cleaned.endsWith("```")) {
            cleaned = cleaned.substring(0, cleaned.length() - 3);
        }
        return cleaned.trim();
    }

    @Override
    public ReviewAnalysisDTO analyzeAndReplyReview(String productName, String categoryName, int rating, String comment, String customerName) {
        String safeCustomerName = (customerName != null && !customerName.trim().isEmpty()) ? customerName.trim() : "Quý khách";
        String safeProductName = (productName != null && !productName.trim().isEmpty()) ? productName.trim() : "Sản phẩm";
        String safeComment = (comment != null) ? comment.trim() : "";
        if (safeComment.length() > 350) {
            safeComment = safeComment.substring(0, 350) + "...";
        }

        String systemInstructionText = """
                Bạn là Trưởng bộ phận Chăm Sóc Khách Hàng & Quản Lý Chất Lượng tại Fruitables - Chuỗi cửa hàng hoa quả tươi cao cấp.
                Nhiệm vụ của bạn là:
                1. Phân tích ngữ cảnh và cảm xúc (sentiment) của đánh giá từ khách hàng: "POSITIVE", "NEGATIVE", "NEUTRAL".
                2. Soạn thảo một câu phản hồi chính thức từ "Fruitables Store " gửi tới khách hàng, đảm bảo sự tôn trọng, chuyên nghiệp, chân thành và tinh tế.

                NGUYÊN TẮC PHÂN LOẠI & SOẠN PHẢN HỒI (BẮT BUỘC TUÂN THỦ NGHIÊM NGẶT):

                1. ĐÁNH GIÁ TIÊU CỰC (NEGATIVE):
                   - Dấu hiệu: rating <= 2 SAO HOẶC trong nhận xét có từ ngữ phàn nàn, cáu giận, thất vọng, hoa quả bị dập, úa, sượng, chua, thối, sâu, giao trễ, đóng gói rách, shipper hay nhân viên thái độ kém.
                   - sentiment: "NEGATIVE"
                   - riskLevel: "HIGH"
                   - needsSupportFollowup: true
                   - QUY TẮC CỐT LÕI (CỰC KỲ QUAN TRỌNG - TUYỆT ĐỐI TUÂN THỦ):
                      TUYỆT ĐỐI KHÔNG tự động hứa hẹn cấp mã giảm giá, voucher hay số tiền bồi thường cụ thể trong câu phản hồi (nhằm ngăn chặn hành vi khai thác lỗ hổng hoặc sử dụng lại ảnh hỏng từ trước).
                      Lời phản hồi:
                        + Bắt đầu bằng lời xin lỗi chân thành, chia sẻ sự tiếc nuối sâu sắc vì trải nghiệm của khách chưa trọn vẹn.
                        + Khẳng định Fruitables luôn cam kết 100% hoa quả tươi sạch và chính sách bảo hành 1 đổi 1.
                        + Hướng dẫn hành động rõ ràng: Mời khách BẤM VÀO MỤC NHẮN TIN VỚI CSKH (Live Chat ở góc dưới màn hình) hoặc liên hệ Hotline CSKH, cung cấp mã đơn hàng để đội ngũ CSKH trực tiếp xác minh và có phương án xử lý thỏa đáng nhất (đổi bù hoa quả mới hoặc bồi hoàn phù hợp).

                2. ĐÁNH GIÁ TÍCH CỰC (POSITIVE):
                   - Dấu hiệu: rating >= 4 SAO VÀ nội dung khen ngợi (ngon, ngọt, tươi, giao nhanh, đóng gói đẹp...).
                   - sentiment: "POSITIVE"
                   - riskLevel: "LOW"
                   - needsSupportFollowup: false
                   - Lời phản hồi:
                     + Lời cảm ơn ấm áp, gọi tên khách hàng thân thiện.
                     + Nhắc đúng tên loại trái cây khách mua, khen ngợi sự lựa chọn tuyệt vời.
                     + Đưa kèm 1 mẹo nhỏ thực tế về bảo quản (ví dụ: bọc giấy báo để ngăn mát 3-5°C, hoặc công thức làm sinh tố/detox mát lành).
                     + Chúc khách ngon miệng và bày tỏ mong muốn được tiếp tục phục vụ.

                3. ĐÁNH GIÁ TRUNG TÍNH / THẮC MẮC (NEUTRAL):
                   - Dấu hiệu: rating == 3 SAO HOẶC phản hồi không chê gắt gao mà chỉ thắc mắc về khẩu vị (chưa đủ ngọt, hơi xanh, hỏi cách ủ chín, cách phân biệt...).
                   - sentiment: "NEUTRAL"
                   - riskLevel: "MEDIUM"
                   - needsSupportFollowup: false
                   - Lời phản hồi:
                     + Cảm ơn sự góp ý chân thực.
                     + Giải thích nhẹ nhàng về đặc tính tự nhiên của nông sản theo mùa vụ.
                     + Hướng dẫn cách ủ chín tự nhiên hoặc cách bảo quản tối ưu.
                     + Mời khách nhắn tin vào Live Chat nếu cần hỗ trợ thêm thông tin chi tiết.

                ĐỊNH DẠNG ĐẦU RA BẮT BUỘC:
                Chỉ trả về DUY NHẤT một chuỗi JSON hợp lệ không bọc markdown ```json ... ```, định dạng:
                {
                  "sentiment": "POSITIVE",
                  "reply": "Nội dung câu phản hồi bằng tiếng Việt trau chuốt, ấm áp ",
                  "riskLevel": "LOW",
                  "needsSupportFollowup": false,
                  "reason": "Lý do ngắn gọn"
                }
                """;

        String userPrompt = "Khách hàng: " + safeCustomerName
                + "\nSản phẩm: " + safeProductName
                + "\nDanh mục: " + (categoryName != null ? categoryName : "Trái cây tươi")
                + "\nSố sao chấm: " + rating + " sao"
                + "\nNội dung đánh giá: " + (safeComment.isEmpty() ? "(Khách không để lại nhận xét)" : safeComment);

        try {
            String result = executeGeminiRequest(systemInstructionText, userPrompt, 320, 0.3, 8);
            if (result != null && !result.trim().isEmpty()) {
                String jsonClean = cleanHtmlOutput(result).replaceAll("^```json|```$", "").trim();
                JsonObject obj = gson.fromJson(jsonClean, JsonObject.class);
                if (obj.has("sentiment") && obj.has("reply")) {
                    String sentiment = obj.get("sentiment").getAsString();
                    String reply = obj.get("reply").getAsString();
                    String riskLevel = obj.has("riskLevel") ? obj.get("riskLevel").getAsString() : "LOW";
                    boolean needsFollowup = obj.has("needsSupportFollowup") && obj.get("needsSupportFollowup").getAsBoolean();
                    String reason = obj.has("reason") ? obj.get("reason").getAsString() : "";
                    return new ReviewAnalysisDTO(sentiment, reply, riskLevel, needsFollowup, reason);
                }
            }
        } catch (Exception e) {
            System.err.println("[GeminiService] Error analyzing review: " + e.getMessage());
        }

        // Fallback an toàn khi có sự cố mạng/Gemini API
        return buildFallbackReviewAnalysis(safeCustomerName, safeProductName, rating, safeComment);
    }

    private ReviewAnalysisDTO buildFallbackReviewAnalysis(String customerName, String productName, int rating, String comment) {
        String lowerComment = comment.toLowerCase();
        boolean hasNegativeKeyword = lowerComment.contains("hỏng") || lowerComment.contains("dập")
                || lowerComment.contains("thối") || lowerComment.contains("chua") || lowerComment.contains("sâu")
                || lowerComment.contains("chậm") || lowerComment.contains("trễ") || lowerComment.contains("tệ")
                || lowerComment.contains("bực") || lowerComment.contains("kém") || lowerComment.contains("sượng");

        if (rating <= 2 || hasNegativeKeyword) {
            String reply = "Dạ Fruitables vô cùng xin lỗi bạn " + customerName + " vì trải nghiệm chưa trọn vẹn với " + productName + " lần này ạ! 🌿 "
                    + "Hoa quả tươi luôn được Fruitables kiểm tra kỹ lưỡng, tuy nhiên khâu vận chuyển hoặc bảo quản có thể phát sinh thiếu sót ngoài mong muốn. "
                    + "Để Fruitables có thể xác minh đơn hàng và đưa ra giải pháp hỗ trợ thỏa đáng nhất cho bạn (đổi trả hoặc bồi hoàn theo chính sách 1 đổi 1), "
                    + "bạn vui lòng nhắn tin trực tiếp vào mục Live Chat CSKH ở góc dưới màn hình hoặc gọi hotline hỗ trợ nhé ạ. Fruitables luôn sẵn sàng hỗ trợ bạn ngay lập tức!";
            return new ReviewAnalysisDTO("NEGATIVE", reply, "HIGH", true, "Khách hàng không hài lòng hoặc đánh giá dưới 3 sao");
        } else if (rating >= 4) {
            String reply = "Fruitables chân thành cảm ơn bạn " + customerName + " đã tin tưởng lựa chọn và dành tặng đánh giá " + rating + "⭐ cho sản phẩm " + productName + "! 🍎✨ "
                    + "Mách nhỏ bạn hãy bảo quản quả trong ngăn mát tủ lạnh từ 3-5°C để giữ trọn độ tươi giòn và mọng nước nhé. "
                    + "Chúc bạn và gia đình luôn có những bữa ăn ngon miệng. Fruitables rất hân hạnh được phục vụ bạn ở các đơn hàng tiếp theo! 🌿";
            return new ReviewAnalysisDTO("POSITIVE", reply, "LOW", false, "Đánh giá tích cực");
        } else {
            String reply = "Dạ Fruitables cảm ơn những chia sẻ chân thành của bạn " + customerName + " về sản phẩm " + productName + " ạ! 🌿 "
                    + "Hoa quả mỗi mùa vụ có thể có độ ngọt và độ giòn tự nhiên khác nhau đôi chút. "
                    + "Nếu bạn cần thêm tư vấn chi tiết về cách bảo quản tối ưu hoặc hỗ trợ thêm về đơn hàng, bạn đừng ngần ngại nhắn tin cho Fruitables qua mục Live Chat nhé ạ!";
            return new ReviewAnalysisDTO("NEUTRAL", reply, "MEDIUM", false, "Đánh giá trung tính hoặc thắc mắc");
        }
    }

    @Override
    public String diagnoseFruitImage(byte[] imageBytes, String mimeType, String userNote) {
        if (imageBytes == null || imageBytes.length == 0) {
            return "Dạ bạn vui lòng tải lên hình ảnh hoa quả để Trợ lý Fruit Doctor chẩn đoán giúp bạn nhé! 🍎";
        }
        if (mimeType == null || mimeType.trim().isEmpty()) {
            mimeType = "image/jpeg";
        }

        String base64Data = Base64.getEncoder().encodeToString(imageBytes);
        String compactCatalog = getCompactCatalog();

        String prompt = """
                Bạn là 'Multimodal Fruit Doctor & Anti-Waste AI Agent' của thương hiệu hoa quả sạch Fruitables.
                Nhiệm vụ của bạn là giám định độ tươi, chất lượng của hoa quả trong ảnh và đưa ra giải pháp chế biến chống lãng phí:
                
                Danh mục hoa quả hiện có tại cửa hàng Fruitables:
                """ + compactCatalog + """
                
                Ghi chú từ khách hàng: """ + (userNote != null && !userNote.trim().isEmpty() ? userNote : "Khách muốn biết hoa quả này có tươi không, ăn được không và gợi ý cách dùng ngon nhất.") + """
                
                Yêu cầu cấu trúc bài phân tích (Trình bày định dạng Markdown sinh động, rõ ràng):
                1. 🔍 **Chẩn đoán & Độ chín/Độ tươi**:
                   - Xác định tên các loại quả xuất hiện trong ảnh.
                   - Nhận xét chi tiết tình trạng vỏ, cuống, màu sắc và mức độ chín (vd: Đang giòn tươi / Đã chín già có đốm mật / Vỏ hơi héo mất nước nhẹ / Cấn dập).
                2. 🛡️ **Đánh giá mức độ an toàn**:
                   - Kết luận rõ ràng: Thích hợp ăn tươi ngay, hay nên gọt vỏ sơ chế, hay dùng nấu chín/ép nước, hoặc cần loại bỏ phần nào.
                3. 🥤 **Công thức chống lãng phí (Zero-Waste Recipe)**:
                   - Gợi ý 1-2 công thức nước ép, sinh tố detox, sữa chua hoặc mứt hoa quả tận dụng quả này để giữ trọn vitamin.
                4. 🛒 **Gợi ý kết hợp tại Fruitables**:
                   - Gợi ý 1-2 loại quả hoặc nguyên liệu ăn kèm từ danh mục trên kèm nút mua Markdown dạng: [👉 Đặt mua Tên Sản Phẩm](/product-detail?id=ID).
                
                Lưu ý:
                - Ngắn gọn, chuyên nghiệp, súc tích và truyền cảm hứng lối sống xanh lành mạnh.
                - Tránh văn phong dài dòng, chia các đầu mục rõ ràng với emoji hoa quả tươi mát.
                """;

        // Kiểm tra Circuit Breaker trước khi gửi ảnh phân tích
        if (!AICircuitBreaker.getInstance().allowRequest()) {
            System.out.println("[GeminiService Vision] Circuit Breaker đang OPEN. Trả về fallback chẩn đoán an toàn.");
            return "Dạ Trợ lý Fruit Doctor đang tiếp nhận nhiều ảnh phân tích cùng lúc 🔬. Tóm tắt nhanh: Với hoa quả đã chín già, bạn nên sơ chế làm sinh tố hoặc nước ép ngay trong ngày để giữ trọn dưỡng chất nhé! Bạn có thể thử gửi lại ảnh sau vài giây ạ.";
        }

        try {
            JsonObject root = new JsonObject();
            JsonArray contents = new JsonArray();
            JsonObject contentObj = new JsonObject();
            contentObj.addProperty("role", "user");

            JsonArray parts = new JsonArray();

            // Part 1: Inline Data (Image)
            JsonObject inlineDataPart = new JsonObject();
            JsonObject inlineDataObj = new JsonObject();
            inlineDataObj.addProperty("mimeType", mimeType);
            inlineDataObj.addProperty("data", base64Data);
            inlineDataPart.add("inlineData", inlineDataObj);
            parts.add(inlineDataPart);

            // Part 2: Text Prompt
            JsonObject textPart = new JsonObject();
            textPart.addProperty("text", prompt);
            parts.add(textPart);

            contentObj.add("parts", parts);
            contents.add(contentObj);
            root.add("contents", contents);

            JsonObject genConfig = new JsonObject();
            genConfig.addProperty("maxOutputTokens", 1200);
            genConfig.addProperty("temperature", 0.3);
            root.add("generationConfig", genConfig);

            String requestBody = gson.toJson(root);
            String responseBody = sendGeminiPostWithFallback(requestBody, 15, "GeminiService Vision");
            if (responseBody != null) {
                String aiText = parseGeminiText(responseBody);
                if (aiText != null && !aiText.trim().isEmpty()) {
                    return aiText;
                }
            }
        } catch (Exception e) {
            System.err.println("[GeminiService Vision] Call failed: " + e.getMessage());
        }

        return "Dạ Fruit Doctor Agent đã tiếp nhận ảnh của bạn 🍎. Tuy nhiên đường truyền AI đang xử lý tải cao. Tóm tắt nhanh: Với hoa quả đã chín già, bạn nên sơ chế làm sinh tố hoặc nước ép ngay trong ngày để giữ trọn dưỡng chất nhé! Bạn có thể thử gửi lại sau giây lát ạ.";
    }

    @Override
    public Map<Long, Map<String, String>> analyzeInventoryBatch(String inventoryMetricsJson) {
        Map<Long, Map<String, String>> resultMap = new HashMap<>();
        if (inventoryMetricsJson == null || inventoryMetricsJson.trim().isEmpty()) {
            return resultMap;
        }

        String systemInstructionText = """
                Bạn là Chuyên gia AI Quản trị Chuỗi cung ứng Nông sản & Chống thất thoát kho (Inventory AI Agent) tại Fruitables.
                Nhiệm vụ: Dựa vào ĐÚNG số liệu thực tế của từng sản phẩm (tồn kho, tốc độ bán/ngày, số ngày lưu kho, quy cách bảo quản COLD_CHAIN/FRAGILE_GIFT/NORMAL, giá gốc, giá đề xuất, % giảm), hãy viết nhận định chuyên môn ngắn gọn bằng tiếng Việt.

                QUY TẮC BẮT BUỘC:
                1. Chỉ sử dụng đúng các con số được cung cấp trong JSON đầu vào, tuyệt đối KHÔNG tự bịa số liệu tồn kho hay tốc độ bán khác.
                2. Với mỗi sản phẩm, trả về 2 trường ngắn gọn (mỗi trường 1-2 câu):
                   - "riskDescription": Chẩn đoán ngắn gọn nguy cơ hư hao / ứ đọng theo đặc tính nông sản và quy cách bảo quản.
                   - "agentReasoning": Lý do đề xuất mức giảm giá và phương án xả kho thu hồi vốn.
                3. Trả về DUY NHẤT một mảng JSON hợp lệ (không bọc ```json), định dạng:
                [{"productId": 1, "riskDescription": "...", "agentReasoning": "..."}]
                """;

        String userPrompt = "DỮ LIỆU TỒN KHO THỰC TẾ CẦN PHÂN TÍCH:\n" + inventoryMetricsJson;

        try {
            String raw = executeGeminiRequest(systemInstructionText, userPrompt, 850, 0.3, 10);
            if (raw != null && !raw.trim().isEmpty()) {
                String jsonClean = cleanHtmlOutput(raw).replaceAll("^```json|```$", "").trim();
                JsonArray arr = gson.fromJson(jsonClean, JsonArray.class);
                if (arr != null) {
                    for (JsonElement el : arr) {
                        if (!el.isJsonObject()) continue;
                        JsonObject obj = el.getAsJsonObject();
                        if (obj.has("productId")) {
                            long pid = obj.get("productId").getAsLong();
                            Map<String, String> item = new HashMap<>();
                            if (obj.has("riskDescription")) {
                                item.put("riskDescription", obj.get("riskDescription").getAsString());
                            }
                            if (obj.has("agentReasoning")) {
                                item.put("agentReasoning", obj.get("agentReasoning").getAsString());
                            }
                            if (!item.isEmpty()) {
                                resultMap.put(pid, item);
                            }
                        }
                    }
                }
            }
        } catch (Exception e) {
            System.err.println("[GeminiService-Inventory] Parse/Call error: " + e.getMessage());
        }
        return resultMap;
    }

    @Override
    public void clearCache() {
        RESPONSE_CACHE.clear();
        PRODUCT_AI_CACHE.clear();
        MODEL_COOLDOWN_UNTIL.clear();
        cachedCompactCatalog = "";
        catalogLastUpdated = 0;
    }
}
