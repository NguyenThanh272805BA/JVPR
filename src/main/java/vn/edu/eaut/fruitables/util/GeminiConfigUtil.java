package vn.edu.eaut.fruitables.util;

import java.io.InputStream;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Properties;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;

public class GeminiConfigUtil {

    private static final List<String> apiKeys = new ArrayList<>();
    private static final AtomicInteger keyRotationIndex = new AtomicInteger(0);
    private static final Map<String, Long> KEY_COOLDOWN_UNTIL = new ConcurrentHashMap<>();
    private static final long DEFAULT_KEY_COOLDOWN_MS = 60 * 1000L; // 60s khi 1 key chạm ngưỡng 429

    private static String model = "gemini-flash-lite-latest";
    private static List<String> fallbackModels = Arrays.asList(
            "gemini-flash-lite-latest", "gemini-3.5-flash-lite", "gemini-3.1-flash-lite", "gemini-3.6-flash", "gemini-3.8-flash"
    );
    private static int maxOutputTokens = 600;
    private static double temperature = 0.4;

    static {
        loadConfig();
    }

    public static synchronized void loadConfig() {
        Set<String> loadedKeys = new LinkedHashSet<>();

        // 1. Kiểm tra biến môi trường hệ thống (Hỗ trợ cả GEMINI_API_KEYS nhiều key và GEMINI_API_KEY đơn)
        String envMultiKeys = System.getenv("GEMINI_API_KEYS");
        if (envMultiKeys != null && !envMultiKeys.trim().isEmpty()) {
            for (String k : envMultiKeys.split(",")) {
                if (!k.trim().isEmpty()) {
                    loadedKeys.add(k.trim());
                }
            }
        }
        String envSingleKey = System.getenv("GEMINI_API_KEY");
        if (envSingleKey != null && !envSingleKey.trim().isEmpty()) {
            loadedKeys.add(envSingleKey.trim());
        }

        // 2. Đọc từ file gemini.properties trong classpath
        try (InputStream input = GeminiConfigUtil.class.getClassLoader().getResourceAsStream("gemini.properties")) {
            if (input != null) {
                Properties prop = new Properties();
                prop.load(input);

                String propMultiKeys = prop.getProperty("gemini.api.keys");
                if (propMultiKeys != null && !propMultiKeys.trim().isEmpty()) {
                    for (String k : propMultiKeys.split(",")) {
                        if (!k.trim().isEmpty()) {
                            loadedKeys.add(k.trim());
                        }
                    }
                }

                String propKey = prop.getProperty("gemini.api.key");
                if (propKey != null && !propKey.trim().isEmpty()) {
                    loadedKeys.add(propKey.trim());
                }

                String propModel = prop.getProperty("gemini.model");
                if (propModel != null && !propModel.trim().isEmpty()) {
                    model = propModel.trim();
                }

                String propFallbacks = prop.getProperty("gemini.fallback.models");
                if (propFallbacks != null && !propFallbacks.trim().isEmpty()) {
                    List<String> parsed = new ArrayList<>();
                    for (String item : propFallbacks.split(",")) {
                        if (!item.trim().isEmpty()) {
                            parsed.add(item.trim());
                        }
                    }
                    if (!parsed.isEmpty()) {
                        fallbackModels = parsed;
                    }
                }

                String propMaxTokens = prop.getProperty("gemini.max.output.tokens");
                if (propMaxTokens != null) {
                    try {
                        maxOutputTokens = Integer.parseInt(propMaxTokens.trim());
                    } catch (NumberFormatException ignored) {}
                }

                String propTemp = prop.getProperty("gemini.temperature");
                if (propTemp != null) {
                    try {
                        temperature = Double.parseDouble(propTemp.trim());
                    } catch (NumberFormatException ignored) {}
                }
            }
        } catch (Exception e) {
            System.err.println("[GeminiConfigUtil] Error loading gemini.properties: " + e.getMessage());
        }

        apiKeys.clear();
        apiKeys.addAll(loadedKeys);
    }

    /**
     * Lấy API Key khả dụng tiếp theo theo cơ chế xoay vòng (Round-Robin) kết hợp tránh key đang bị giới hạn token/quota.
     */
    public static String getApiKey() {
        if (apiKeys.isEmpty()) {
            loadConfig();
        }
        if (apiKeys.isEmpty()) {
            return "";
        }
        if (apiKeys.size() == 1) {
            return apiKeys.get(0);
        }

        long now = System.currentTimeMillis();
        int size = apiKeys.size();
        int startIdx = Math.abs(keyRotationIndex.getAndIncrement());

        for (int i = 0; i < size; i++) {
            String candidateKey = apiKeys.get((startIdx + i) % size);
            Long cooldownUntil = KEY_COOLDOWN_UNTIL.get(candidateKey);
            if (cooldownUntil == null || cooldownUntil <= now) {
                return candidateKey;
            }
        }

        // Nếu tất cả key đều đang cooldown, trả về key theo vòng xoay
        return apiKeys.get(startIdx % size);
    }

    public static List<String> getAllApiKeys() {
        if (apiKeys.isEmpty()) {
            loadConfig();
        }
        return Collections.unmodifiableList(apiKeys);
    }

    /**
     * Đánh dấu tạm ngưng sử dụng 1 API Key khi gặp lỗi 429 (tràn token / hết quota phút) hoặc 403.
     */
    public static void markKeyCooldown(String key) {
        markKeyCooldown(key, DEFAULT_KEY_COOLDOWN_MS);
    }

    public static void markKeyCooldown(String key, long durationMs) {
        if (key != null && !key.isEmpty()) {
            KEY_COOLDOWN_UNTIL.put(key, System.currentTimeMillis() + Math.max(15000L, durationMs));
        }
    }

    public static void clearKeyCooldown(String key) {
        if (key != null) {
            KEY_COOLDOWN_UNTIL.remove(key);
        }
    }

    public static String getModel() {
        return model;
    }

    public static int getMaxOutputTokens() {
        return maxOutputTokens;
    }

    public static double getTemperature() {
        return temperature;
    }

    public static String getApiUrl() {
        return getApiUrl(getModel(), getApiKey());
    }

    public static String getApiUrl(String targetModel) {
        return getApiUrl(targetModel, getApiKey());
    }

    public static String getApiUrl(String targetModel, String targetKey) {
        String resolvedModel = (targetModel != null && !targetModel.trim().isEmpty()) ? targetModel.trim() : getModel();
        String resolvedKey = (targetKey != null && !targetKey.trim().isEmpty()) ? targetKey.trim() : getApiKey();
        return "https://generativelanguage.googleapis.com/v1beta/models/" + resolvedModel + ":generateContent?key=" + resolvedKey;
    }

    /**
     * Trả về danh sách model ứng viên theo thứ tự ưu tiên (ưu tiên các dòng flash-lite nhẹ & ổn định trước,
     * đẩy các model hay quá tải 503/timeout như gemini-3.8-flash xuống cuối).
     */
    public static List<String> getCandidateModels() {
        Set<String> ordered = new LinkedHashSet<>();
        if (getModel() != null && !getModel().trim().isEmpty()) {
            ordered.add(getModel().trim());
        }
        if (fallbackModels != null) {
            ordered.addAll(fallbackModels);
        }
        return new ArrayList<>(ordered);
    }

    public static boolean isConfigured() {
        return !getApiKey().trim().isEmpty();
    }
}
