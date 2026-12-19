package vn.edu.eaut.fruitables.util;

import java.text.Normalizer;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;

public class DistanceAndShippingUtil {

    // Tọa độ trung tâm cửa hàng/kho Fruitables (Đường Trịnh Văn Bô, Nam Từ Liêm, Hà Nội)
    public static final double STORE_LAT = 21.0381;
    public static final double STORE_LNG = 105.7468;
    public static final String STORE_ADDRESS = "Đường Trịnh Văn Bô, Nam Từ Liêm, Hà Nội";

    // Bảng cự ly ước lượng (km) cho 30 quận/huyện/thị xã Hà Nội tính từ kho Nam Từ Liêm
    private static final Map<String, Double> HANOI_DISTRICT_DISTANCES = new HashMap<>();

    // Tọa độ GPS đại diện cho toàn bộ 63 tỉnh/thành phố Việt Nam (và các tên gọi khác)
    private static final Map<String, double[]> PROVINCE_COORDS = new LinkedHashMap<>();

    // Tọa độ GPS các khu vực/địa danh xa trung tâm tỉnh (đảo, vùng núi cao, thành phố lớn)
    private static final Map<String, double[]> NOTABLE_DESTINATION_COORDS = new LinkedHashMap<>();

    // Các tỉnh miền núi phía Bắc có đường đèo dốc hệ số uốn lượn cao hơn
    private static final String[] MOUNTAIN_PROVINCES = {
            "lai chau", "dien bien", "ha giang", "cao bang", "son la", "lao cai", "yen bai", "bac kan", "lang son"
    };

    static {
        HANOI_DISTRICT_DISTANCES.put("nam tu liem", 3.0);
        HANOI_DISTRICT_DISTANCES.put("bac tu liem", 5.0);
        HANOI_DISTRICT_DISTANCES.put("cau giay", 4.5);
        HANOI_DISTRICT_DISTANCES.put("hoai duc", 6.5);
        HANOI_DISTRICT_DISTANCES.put("ha dong", 8.5);
        HANOI_DISTRICT_DISTANCES.put("thanh xuan", 7.5);
        HANOI_DISTRICT_DISTANCES.put("tay ho", 9.5);
        HANOI_DISTRICT_DISTANCES.put("dong da", 9.0);
        HANOI_DISTRICT_DISTANCES.put("ba dinh", 9.5);
        HANOI_DISTRICT_DISTANCES.put("hai ba trung", 12.0);
        HANOI_DISTRICT_DISTANCES.put("hoan kiem", 13.0);
        HANOI_DISTRICT_DISTANCES.put("hoang mai", 14.5);
        HANOI_DISTRICT_DISTANCES.put("long bien", 18.0);
        HANOI_DISTRICT_DISTANCES.put("dong anh", 18.0);
        HANOI_DISTRICT_DISTANCES.put("gia lam", 22.0);
        HANOI_DISTRICT_DISTANCES.put("dan phuong", 12.0);
        HANOI_DISTRICT_DISTANCES.put("thanh tri", 16.0);
        HANOI_DISTRICT_DISTANCES.put("thanh oai", 20.0);
        HANOI_DISTRICT_DISTANCES.put("me linh", 22.0);
        HANOI_DISTRICT_DISTANCES.put("soc son", 30.0);
        HANOI_DISTRICT_DISTANCES.put("thach that", 25.0);
        HANOI_DISTRICT_DISTANCES.put("quoc oai", 20.0);
        HANOI_DISTRICT_DISTANCES.put("phuc tho", 26.0);
        HANOI_DISTRICT_DISTANCES.put("chuong my", 25.0);
        HANOI_DISTRICT_DISTANCES.put("son tay", 38.0);
        HANOI_DISTRICT_DISTANCES.put("ba vi", 50.0);
        HANOI_DISTRICT_DISTANCES.put("thuong tin", 28.0);
        HANOI_DISTRICT_DISTANCES.put("phu xuyen", 38.0);
        HANOI_DISTRICT_DISTANCES.put("ung hoa", 40.0);
        HANOI_DISTRICT_DISTANCES.put("my duc", 48.0);

        // Địa danh/huyện đảo/thành phố đặc thù xa trung tâm tỉnh
        NOTABLE_DESTINATION_COORDS.put("phu quoc", new double[]{10.2899, 103.9840});
        NOTABLE_DESTINATION_COORDS.put("con dao", new double[]{8.6833, 106.6000});
        NOTABLE_DESTINATION_COORDS.put("mong cai", new double[]{21.5247, 107.9662});
        NOTABLE_DESTINATION_COORDS.put("sa pa", new double[]{22.3364, 103.8438});
        NOTABLE_DESTINATION_COORDS.put("sapa", new double[]{22.3364, 103.8438});
        NOTABLE_DESTINATION_COORDS.put("moc chau", new double[]{20.8475, 104.6422});
        NOTABLE_DESTINATION_COORDS.put("meo vac", new double[]{23.1645, 105.4050});
        NOTABLE_DESTINATION_COORDS.put("dong van", new double[]{23.2775, 105.3627});
        NOTABLE_DESTINATION_COORDS.put("mu cang chai", new double[]{21.8490, 104.0882});
        NOTABLE_DESTINATION_COORDS.put("cam ranh", new double[]{11.9214, 109.1591});
        NOTABLE_DESTINATION_COORDS.put("bao loc", new double[]{11.5480, 107.8077});
        NOTABLE_DESTINATION_COORDS.put("da lat", new double[]{11.9404, 108.4583});
        NOTABLE_DESTINATION_COORDS.put("nha trang", new double[]{12.2388, 109.1967});
        NOTABLE_DESTINATION_COORDS.put("quy nhon", new double[]{13.7820, 109.2197});
        NOTABLE_DESTINATION_COORDS.put("phan thiet", new double[]{10.9289, 108.1021});
        NOTABLE_DESTINATION_COORDS.put("buon ma thuot", new double[]{12.6667, 108.0500});
        NOTABLE_DESTINATION_COORDS.put("pleiku", new double[]{13.9833, 108.0000});
        NOTABLE_DESTINATION_COORDS.put("thu duc", new double[]{10.8494, 106.7537});
        NOTABLE_DESTINATION_COORDS.put("can gio", new double[]{10.4112, 106.9547});
        NOTABLE_DESTINATION_COORDS.put("cu chi", new double[]{10.9736, 106.4932});
        NOTABLE_DESTINATION_COORDS.put("bien hoa", new double[]{10.9460, 106.8427});
        NOTABLE_DESTINATION_COORDS.put("ha tien", new double[]{10.3831, 104.4875});
        NOTABLE_DESTINATION_COORDS.put("nam can", new double[]{8.7580, 104.9880});
        NOTABLE_DESTINATION_COORDS.put("dat mui", new double[]{8.6064, 104.7364});
        NOTABLE_DESTINATION_COORDS.put("vung tau", new double[]{10.3460, 107.0843});

        // 63 tỉnh/thành phố Việt Nam
        PROVINCE_COORDS.put("ha noi", new double[]{21.0278, 105.8342});
        PROVINCE_COORDS.put("hung yen", new double[]{20.6464, 106.0511});
        PROVINCE_COORDS.put("bac ninh", new double[]{21.1861, 106.0763});
        PROVINCE_COORDS.put("vinh phuc", new double[]{21.3089, 105.6049});
        PROVINCE_COORDS.put("ha nam", new double[]{20.5411, 105.9229});
        PROVINCE_COORDS.put("hai duong", new double[]{20.9373, 106.3146});
        PROVINCE_COORDS.put("hai phong", new double[]{20.8449, 106.6881});
        PROVINCE_COORDS.put("quang ninh", new double[]{20.9505, 107.0734});
        PROVINCE_COORDS.put("nam dinh", new double[]{20.4388, 106.1621});
        PROVINCE_COORDS.put("thai binh", new double[]{20.4463, 106.3366});
        PROVINCE_COORDS.put("ninh binh", new double[]{20.2506, 105.9745});
        PROVINCE_COORDS.put("thai nguyen", new double[]{21.5672, 105.8252});
        PROVINCE_COORDS.put("phu tho", new double[]{21.3227, 105.4020});
        PROVINCE_COORDS.put("bac giang", new double[]{21.2819, 106.1975});
        PROVINCE_COORDS.put("hoa binh", new double[]{20.8172, 105.3376});
        PROVINCE_COORDS.put("tuyen quang", new double[]{21.8236, 105.2142});
        PROVINCE_COORDS.put("yen bai", new double[]{21.7168, 104.8986});
        PROVINCE_COORDS.put("lao cai", new double[]{22.4809, 103.9755});
        PROVINCE_COORDS.put("son la", new double[]{21.3256, 103.9188});
        PROVINCE_COORDS.put("dien bien", new double[]{21.3860, 103.0230});
        PROVINCE_COORDS.put("lai chau", new double[]{22.3964, 103.4582});
        PROVINCE_COORDS.put("ha giang", new double[]{22.8233, 104.9836});
        PROVINCE_COORDS.put("cao bang", new double[]{22.6657, 106.2579});
        PROVINCE_COORDS.put("bac kan", new double[]{22.1470, 105.8348});
        PROVINCE_COORDS.put("bac can", new double[]{22.1470, 105.8348});
        PROVINCE_COORDS.put("lang son", new double[]{21.8537, 106.7615});

        // Bắc Trung Bộ & Duyên hải Miền Trung
        PROVINCE_COORDS.put("thanh hoa", new double[]{19.8067, 105.7852});
        PROVINCE_COORDS.put("nghe an", new double[]{18.6796, 105.6813});
        PROVINCE_COORDS.put("ha tinh", new double[]{18.3559, 105.8877});
        PROVINCE_COORDS.put("quang binh", new double[]{17.4676, 106.6223});
        PROVINCE_COORDS.put("quang tri", new double[]{16.8163, 107.1003});
        PROVINCE_COORDS.put("thua thien hue", new double[]{16.4637, 107.5909});
        PROVINCE_COORDS.put("hue", new double[]{16.4637, 107.5909});
        PROVINCE_COORDS.put("da nang", new double[]{16.0544, 108.2022});
        PROVINCE_COORDS.put("quang nam", new double[]{15.5736, 108.4740});
        PROVINCE_COORDS.put("quang ngai", new double[]{15.1214, 108.8044});
        PROVINCE_COORDS.put("binh dinh", new double[]{13.7820, 109.2197});
        PROVINCE_COORDS.put("phu yen", new double[]{13.0955, 109.3209});
        PROVINCE_COORDS.put("khanh hoa", new double[]{12.2388, 109.1967});
        PROVINCE_COORDS.put("ninh thuan", new double[]{11.5643, 108.9886});
        PROVINCE_COORDS.put("binh thuan", new double[]{10.9289, 108.1021});

        // Tây Nguyên
        PROVINCE_COORDS.put("kon tum", new double[]{14.3497, 108.0005});
        PROVINCE_COORDS.put("gia lai", new double[]{13.9833, 108.0000});
        PROVINCE_COORDS.put("dak lak", new double[]{12.6667, 108.0500});
        PROVINCE_COORDS.put("dac lac", new double[]{12.6667, 108.0500});
        PROVINCE_COORDS.put("dak nong", new double[]{12.0033, 107.6907});
        PROVINCE_COORDS.put("dac nong", new double[]{12.0033, 107.6907});
        PROVINCE_COORDS.put("lam dong", new double[]{11.9404, 108.4583});

        // Đông Nam Bộ & Đồng bằng sông Cửu Long
        PROVINCE_COORDS.put("ho chi minh", new double[]{10.7769, 106.7009});
        PROVINCE_COORDS.put("tp hcm", new double[]{10.7769, 106.7009});
        PROVINCE_COORDS.put("sai gon", new double[]{10.7769, 106.7009});
        PROVINCE_COORDS.put("binh duong", new double[]{10.9804, 106.6519});
        PROVINCE_COORDS.put("dong nai", new double[]{10.9460, 106.8427});
        PROVINCE_COORDS.put("ba ria vung tau", new double[]{10.3460, 107.0843});
        PROVINCE_COORDS.put("ba ria", new double[]{10.4960, 107.1684});
        PROVINCE_COORDS.put("tay ninh", new double[]{11.3352, 106.1099});
        PROVINCE_COORDS.put("binh phuoc", new double[]{11.5350, 106.8902});
        PROVINCE_COORDS.put("long an", new double[]{10.5330, 106.4112});
        PROVINCE_COORDS.put("tien giang", new double[]{10.3600, 106.3600});
        PROVINCE_COORDS.put("ben tre", new double[]{10.2434, 106.3756});
        PROVINCE_COORDS.put("tra vinh", new double[]{9.9347, 106.3453});
        PROVINCE_COORDS.put("vinh long", new double[]{10.2537, 105.9722});
        PROVINCE_COORDS.put("dong thap", new double[]{10.4563, 105.6368});
        PROVINCE_COORDS.put("an giang", new double[]{10.3864, 105.4352});
        PROVINCE_COORDS.put("kien giang", new double[]{10.0125, 105.0809});
        PROVINCE_COORDS.put("can tho", new double[]{10.0452, 105.7469});
        PROVINCE_COORDS.put("hau giang", new double[]{9.7845, 105.4701});
        PROVINCE_COORDS.put("soc trang", new double[]{9.6025, 105.9739});
        PROVINCE_COORDS.put("bac lieu", new double[]{9.2941, 105.7278});
        PROVINCE_COORDS.put("ca mau", new double[]{9.1769, 105.1524});
    }

    /**
     * Kiểm tra người dùng đã cung cấp thông tin vị trí/địa chỉ hay chưa
     */
    public static boolean hasValidLocationInput(String province, String district, String ward, String street, Double lat, Double lng) {
        if (lat != null && lng != null && (lat != 0.0 || lng != 0.0)) {
            return true;
        }
        return !isBlank(province) || !isBlank(district) || !isBlank(ward) || !isBlank(street);
    }

    private static boolean isBlank(String s) {
        return s == null || s.trim().isEmpty();
    }

    /**
     * Chuẩn hóa chuỗi tiếng Việt không dấu, chữ thường để so sánh
     */
    public static String normalizeText(String input) {
        if (input == null) return "";
        String nfdNormalizedString = Normalizer.normalize(input.trim().toLowerCase(), Normalizer.Form.NFD);
        Pattern pattern = Pattern.compile("\\p{InCombiningDiacriticalMarks}+");
        return pattern.matcher(nfdNormalizedString)
                .replaceAll("")
                .replaceAll("đ", "d")
                .replaceAll("[^a-z0-9\\s]", " ")
                .replaceAll("\\s+", " ")
                .trim();
    }

    /**
     * Tính khoảng cách đường cong mặt cầu Haversine (km) theo tọa độ GPS (hệ số mặc định 1.25)
     */
    public static double calculateHaversine(double lat1, double lon1, double lat2, double lon2) {
        return calculateRoadDistanceKm(lat1, lon1, lat2, lon2, 1.25);
    }

    /**
     * Tính khoảng cách đường bộ ước lượng từ tọa độ GPS dựa trên Haversine và hệ số tuyến đường
     */
    public static double calculateRoadDistanceKm(double lat1, double lon1, double lat2, double lon2, double roadFactor) {
        final int R = 6371; // Bán kính trái đất (km)
        double latDistance = Math.toRadians(lat2 - lat1);
        double lonDistance = Math.toRadians(lon2 - lon1);
        double a = Math.sin(latDistance / 2) * Math.sin(latDistance / 2)
                + Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
                * Math.sin(lonDistance / 2) * Math.sin(lonDistance / 2);
        double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        double straightKm = R * c;
        return Math.round(straightKm * roadFactor * 10.0) / 10.0;
    }

    private static double resolveInterProvinceRoadFactor(double straightKm, String normLocation) {
        for (String mProv : MOUNTAIN_PROVINCES) {
            if (normLocation.contains(mProv)) {
                return 1.45;
            }
        }
        if (straightKm > 900.0) {
            return 1.42; // Tuyến đường bộ Bắc - Nam (QL1A / Đường Hồ Chí Minh)
        }
        if (straightKm > 300.0) {
            return 1.26; // Tuyến miền Trung
        }
        if (straightKm > 60.0) {
            return 1.24; // Liên tỉnh đồng bằng / trung du
        }
        return 1.22; // Cự ly gần lân cận Hà Nội
    }

    private static double computeStraightKm(double lat1, double lon1, double lat2, double lon2) {
        final int R = 6371;
        double latDistance = Math.toRadians(lat2 - lat1);
        double lonDistance = Math.toRadians(lon2 - lon1);
        double a = Math.sin(latDistance / 2) * Math.sin(latDistance / 2)
                + Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
                * Math.sin(lonDistance / 2) * Math.sin(lonDistance / 2);
        double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        return R * c;
    }

    private static double[] findLongestMatchCoords(String text, Map<String, double[]> coordMap) {
        if (text == null || text.isEmpty()) return null;
        List<String> keys = new ArrayList<>(coordMap.keySet());
        keys.sort(Comparator.comparingInt(String::length).reversed());
        String padded = " " + text + " ";
        for (String key : keys) {
            if (padded.contains(" " + key + " ")) {
                return coordMap.get(key);
            }
        }
        for (String key : keys) {
            if (text.contains(key)) {
                return coordMap.get(key);
            }
        }
        return null;
    }

    /**
     * Phân tích địa chỉ giao hàng xem đơn hàng có nằm trong phạm vi Hà Nội hay không.
     * - Trả về true nếu địa chỉ thuộc Hà Nội (hoặc chứa quận/huyện Hà Nội mà không thuộc tỉnh khác).
     * - Trả về false nếu địa chỉ thuộc các tỉnh/thành phố khác ngoài Hà Nội.
     */
    public static boolean isHanoiAddress(String shippingAddress, Double distanceKm) {
        String norm = normalizeText(shippingAddress);
        if (!norm.isEmpty()) {
            // 1. Nếu chuỗi địa chỉ có chứa rõ "ha noi" hoặc viết tắt "tp hn", "tphn" ở cuối
            if (norm.contains("ha noi") || norm.endsWith(" hn") || norm.contains(" tp hn ")) {
                return true;
            }

            // 2. Kiểm tra xem có khớp với tỉnh/thành phố khác ngoài Hà Nội hay không
            for (String provKey : PROVINCE_COORDS.keySet()) {
                if ("ha noi".equals(provKey)) continue;
                String padded = " " + norm + " ";
                if (padded.contains(" " + provKey + " ")) {
                    return false;
                }
            }
            for (String notableKey : NOTABLE_DESTINATION_COORDS.keySet()) {
                String padded = " " + norm + " ";
                if (padded.contains(" " + notableKey + " ")) {
                    return false;
                }
            }

            // 3. Kiểm tra xem có chứa tên 1 trong 30 quận/huyện/thị xã của Hà Nội không
            for (String districtKey : HANOI_DISTRICT_DISTANCES.keySet()) {
                String padded = " " + norm + " ";
                if (padded.contains(" " + districtKey + " ")) {
                    return true;
                }
            }
        }

        // 4. Dựa vào khoảng cách km nếu địa chỉ ghi ngắn gọn
        if (distanceKm != null && distanceKm > 0) {
            return distanceKm <= 50.0;
        }

        // Mặc định nếu không ghi tỉnh khác và không vượt 50km thì coi là nội vùng cửa hàng (Hà Nội)
        return norm.isEmpty() || !norm.contains("tinh ");
    }

    /**
     * Trích xuất tên khu vực (Hà Nội hoặc tên Tỉnh/Thành ngoài Hà Nội) để hiển thị trên trang điều phối
     */
    public static String detectRegionName(String shippingAddress, Double distanceKm) {
        if (isHanoiAddress(shippingAddress, distanceKm)) {
            return "Hà Nội";
        }
        String norm = normalizeText(shippingAddress);
        if (!norm.isEmpty()) {
            String padded = " " + norm + " ";
            List<String> provKeys = new ArrayList<>(PROVINCE_COORDS.keySet());
            provKeys.sort(Comparator.comparingInt(String::length).reversed());
            for (String key : provKeys) {
                if ("ha noi".equals(key)) continue;
                if (padded.contains(" " + key + " ")) {
                    return capitalizeWords(key);
                }
            }
            for (String key : NOTABLE_DESTINATION_COORDS.keySet()) {
                if (padded.contains(" " + key + " ")) {
                    return capitalizeWords(key);
                }
            }
        }
        return "Ngoại tỉnh";
    }

    private static String capitalizeWords(String input) {
        if (input == null || input.isEmpty()) return "";
        String[] parts = input.split("\\s+");
        StringBuilder sb = new StringBuilder();
        for (String p : parts) {
            if (!p.isEmpty()) {
                sb.append(Character.toUpperCase(p.charAt(0))).append(p.substring(1)).append(" ");
            }
        }
        return sb.toString().trim();
    }

    /**
     * Ước tính khoảng cách (km) từ địa chỉ hành chính trên toàn quốc (63 tỉnh/thành + 30 quận/huyện Hà Nội)
     */
    public static double estimateDistance(String province, String district, String ward, String street, Double lat, Double lng) {
        if (!hasValidLocationInput(province, district, ward, street, lat, lng)) {
            return 0.0;
        }

        // 1. Nếu có tọa độ GPS chính xác
        if (lat != null && lng != null && (lat != 0.0 || lng != 0.0)) {
            double straightKm = computeStraightKm(STORE_LAT, STORE_LNG, lat, lng);
            double factor = resolveInterProvinceRoadFactor(straightKm, normalizeText(province + " " + district));
            return Math.max(1.0, Math.round(straightKm * factor * 10.0) / 10.0);
        }

        String normProvince = normalizeText(province);
        String normDistrict = normalizeText(district);
        String normWard = normalizeText(ward);
        String normStreet = normalizeText(street);
        String combinedAll = (normProvince + " " + normDistrict + " " + normWard + " " + normStreet).trim();

        // 2. Nếu nằm trong Hà Nội (kiểm tra theo province hoặc chuỗi đầy đủ nếu province bị trống)
        boolean isHanoi = normProvince.contains("ha noi")
                || (normProvince.isEmpty() && (combinedAll.contains("ha noi") || combinedAll.contains(" hn ")));

        if (isHanoi) {
            String districtSearchSpace = !normDistrict.isEmpty() ? normDistrict : combinedAll;
            for (Map.Entry<String, Double> entry : HANOI_DISTRICT_DISTANCES.entrySet()) {
                if (districtSearchSpace.contains(entry.getKey())) {
                    return entry.getValue();
                }
            }
            return 8.0; // Trung bình nội thành Hà Nội nếu chưa xác định rõ quận
        }

        // 3. Kiểm tra các địa danh / huyện đảo / thành phố đặc thù xa trung tâm tỉnh (Phú Quốc, Sa Pa, Đà Lạt, Vũng Tàu...)
        String subAreaText = (normDistrict + " " + normWard + " " + normStreet).trim();
        double[] notableCoords = findLongestMatchCoords(subAreaText, NOTABLE_DESTINATION_COORDS);
        if (notableCoords != null) {
            double straightKm = computeStraightKm(STORE_LAT, STORE_LNG, notableCoords[0], notableCoords[1]);
            double factor = resolveInterProvinceRoadFactor(straightKm, combinedAll);
            return Math.max(1.0, Math.round(straightKm * factor * 10.0) / 10.0);
        }

        // 4. Tra cứu tọa độ 63 tỉnh/thành phố theo normProvince trước, sau đó fallback sang chuỗi địa chỉ đầy đủ
        double[] provCoords = findLongestMatchCoords(normProvince, PROVINCE_COORDS);
        if (provCoords == null) {
            provCoords = findLongestMatchCoords(combinedAll, PROVINCE_COORDS);
        }
        if (provCoords != null) {
            double straightKm = computeStraightKm(STORE_LAT, STORE_LNG, provCoords[0], provCoords[1]);
            if (straightKm < 1.0) {
                return 8.0;
            }
            double factor = resolveInterProvinceRoadFactor(straightKm, combinedAll);
            return Math.max(1.0, Math.round(straightKm * factor * 10.0) / 10.0);
        }

        // 5. Fallback cho địa chỉ cũ chỉ ghi quận Hà Nội mà quên ghi "Hà Nội"
        if (normProvince.isEmpty()) {
            for (Map.Entry<String, Double> entry : HANOI_DISTRICT_DISTANCES.entrySet()) {
                if (combinedAll.contains(entry.getKey())) {
                    return entry.getValue();
                }
            }
            return 12.0;
        }

        // 6. Ngoại tỉnh không nhận diện được tên -> ước lượng trung bình liên tỉnh
        return 120.0;
    }

    /**
     * Kết quả tính toán phí vận chuyển chi tiết
     */
    public static class ShippingCalculationResult {
        public double distanceKm;
        public double baseShippingFee;
        public double weightSurcharge;
        public double storageSurcharge;
        public double rawShippingFee;
        public double shippingDiscount;
        public double finalShippingFee;
        public int totalWeightGram;
        public boolean isFreeShipping;
        public String note;

        public ShippingCalculationResult() {}
    }

    /**
     * Tính toán tổng cước vận chuyển chi tiết (hàm đơn điệu tăng liên tục theo khoảng cách km)
     */
    public static ShippingCalculationResult calculateShipping(
            double distanceKm,
            int totalWeightGram,
            boolean hasColdChain,
            boolean hasFragileGift,
            boolean hasFreeShippingProduct,
            double cartTotal,
            String appliedCouponType,
            double appliedCouponDiscountValue) {

        ShippingCalculationResult result = new ShippingCalculationResult();
        double safeDist = Math.max(0.0, distanceKm);
        result.distanceKm = Math.round(safeDist * 10.0) / 10.0;
        result.totalWeightGram = Math.max(500, totalWeightGram);

        // 1. Phí theo khoảng cách (liên tục & đơn điệu tăng, không bị giảm ngược ở mốc 50km)
        double baseFee;
        if (safeDist <= 3.0) {
            baseFee = 15000.0;
        } else if (safeDist <= 15.0) {
            baseFee = 15000.0 + (safeDist - 3.0) * 4000.0; // tại 15km = 63.000đ
        } else if (safeDist <= 50.0) {
            baseFee = 63000.0 + (safeDist - 15.0) * 1800.0; // tại 50km = 126.000đ
        } else if (safeDist <= 300.0) {
            baseFee = 126000.0 + (safeDist - 50.0) * 350.0; // tại 300km = 213.500đ
        } else {
            // Đường dài toàn quốc > 300km (đến 1.800 - 2.000km): +120đ/km, trần cước cơ bản 400.000đ
            baseFee = 213500.0 + Math.min(186500.0, (safeDist - 300.0) * 120.0);
        }
        result.baseShippingFee = Math.round(baseFee);

        // 2. Phụ phí cân nặng: vượt quá 5kg (5000g) thì mỗi kg thêm 5.000đ
        double weightSurcharge = 0;
        if (result.totalWeightGram > 5000) {
            int extraKg = (int) Math.ceil((result.totalWeightGram - 5000) / 1000.0);
            weightSurcharge = extraKg * 5000.0;
        }
        result.weightSurcharge = weightSurcharge;

        // 3. Phụ phí bảo quản lạnh & giỏ quà biếu chống dập
        double storageSurcharge = 0;
        if (hasColdChain) {
            storageSurcharge += 10000.0;
        }
        if (hasFragileGift) {
            storageSurcharge += 20000.0;
        }
        result.storageSurcharge = storageSurcharge;

        // Tổng cước thô trước khi giảm giá
        result.rawShippingFee = result.baseShippingFee + result.weightSurcharge + result.storageSurcharge;

        // 4. Giảm giá vận chuyển (Freeship policy & Voucher)
        double discount = 0;
        StringBuilder noteBuilder = new StringBuilder();

        if (hasFreeShippingProduct) {
            discount = result.rawShippingFee;
            noteBuilder.append("Miễn phí 100% cước vận chuyển từ sản phẩm tài trợ.");
        } else {
            if (cartTotal >= 500000.0 && safeDist <= 15.0) {
                double autoDiscount = Math.min(30000.0, result.rawShippingFee);
                discount = Math.max(discount, autoDiscount);
                noteBuilder.append("Đơn từ 500.000đ được hỗ trợ 30.000đ cước ship (<=15km). ");
            }

            if ("FREESHIP".equalsIgnoreCase(appliedCouponType) && appliedCouponDiscountValue > 0) {
                double voucherDiscount = Math.min(appliedCouponDiscountValue, result.rawShippingFee);
                if (voucherDiscount > discount) {
                    discount = voucherDiscount;
                }
                noteBuilder.append("Đã áp dụng mã Voucher Freeship: -").append(String.format("%,.0f", discount)).append("₫. ");
            }
        }

        result.shippingDiscount = Math.round(discount);
        result.finalShippingFee = Math.max(0, result.rawShippingFee - result.shippingDiscount);
        result.isFreeShipping = (result.finalShippingFee == 0);
        result.note = noteBuilder.toString().trim();

        return result;
    }
}
