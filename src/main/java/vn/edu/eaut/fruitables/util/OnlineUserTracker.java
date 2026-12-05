package vn.edu.eaut.fruitables.util;

import vn.edu.eaut.fruitables.model.entity.UserModel;

import javax.servlet.http.HttpSession;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Quản lý trạng thái hoạt động trực tuyến (Real-time Online Presence)
 * và đồng bộ phiên đăng nhập (Session Sync / Force Logout) khi Admin thay đổi quyền hoặc khóa tài khoản.
 */
public final class OnlineUserTracker {

    // Người dùng được coi là đang online nếu có session hoạt động và có tương tác/heartbeat trong 90 giây gần nhất
    public static final long ONLINE_TIMEOUT_MS = 90_000L;

    // userId -> tập các sessionId đang đăng nhập của user đó
    private static final ConcurrentHashMap<Long, Set<String>> USER_SESSIONS = new ConcurrentHashMap<>();
    // sessionId -> userId
    private static final ConcurrentHashMap<String, Long> SESSION_TO_USER = new ConcurrentHashMap<>();
    // sessionId -> HttpSession (để đồng bộ USERMODEL hoặc force logout tức thì)
    private static final ConcurrentHashMap<String, HttpSession> ACTIVE_SESSIONS = new ConcurrentHashMap<>();
    // userId -> thời điểm hoạt động/heartbeat cuối cùng (epoch ms)
    private static final ConcurrentHashMap<Long, Long> LAST_ACTIVITY = new ConcurrentHashMap<>();

    private OnlineUserTracker() {}

    /**
     * Ghi nhận user vừa đăng nhập hoặc đang hoạt động với session hiện tại.
     */
    public static void markOnline(Long userId, HttpSession session) {
        if (userId == null || session == null) return;
        String sessionId = session.getId();

        // Nếu session này trước đó thuộc user khác, gỡ bỏ mapping cũ trước
        Long previousUserId = SESSION_TO_USER.put(sessionId, userId);
        if (previousUserId != null && !previousUserId.equals(userId)) {
            Set<String> prevSet = USER_SESSIONS.get(previousUserId);
            if (prevSet != null) {
                prevSet.remove(sessionId);
                if (prevSet.isEmpty()) {
                    USER_SESSIONS.remove(previousUserId);
                }
            }
        }

        ACTIVE_SESSIONS.put(sessionId, session);
        USER_SESSIONS.computeIfAbsent(userId, k -> ConcurrentHashMap.newKeySet()).add(sessionId);
        LAST_ACTIVITY.put(userId, System.currentTimeMillis());
    }

    /**
     * Cập nhật heartbeat / thời điểm hoạt động gần nhất cho user.
     */
    public static void touch(Long userId, HttpSession session) {
        markOnline(userId, session);
    }

    /**
     * Gỡ bỏ session khi user đăng xuất hoặc session hết hạn (timeout).
     */
    public static void markSessionDestroyed(HttpSession session) {
        if (session == null) return;
        String sessionId = session.getId();
        ACTIVE_SESSIONS.remove(sessionId);

        Long userId = SESSION_TO_USER.remove(sessionId);
        if (userId != null) {
            Set<String> sessions = USER_SESSIONS.get(userId);
            if (sessions != null) {
                sessions.remove(sessionId);
                if (sessions.isEmpty()) {
                    USER_SESSIONS.remove(userId);
                    // Giữ lại LAST_ACTIVITY để hiển thị "hoạt động X phút trước" nhưng đặt lùi nếu cần?
                    // Không cần sửa LAST_ACTIVITY vì isOnline kiểm tra USER_SESSIONS trước.
                }
            }
        }
    }

    /**
     * Kiểm tra một userId có đang thực sự online theo thời gian thực hay không.
     */
    public static boolean isOnline(Long userId) {
        if (userId == null) return false;
        Set<String> sessions = USER_SESSIONS.get(userId);
        if (sessions == null || sessions.isEmpty()) {
            return false;
        }
        Long lastAct = LAST_ACTIVITY.get(userId);
        if (lastAct == null) return false;
        return (System.currentTimeMillis() - lastAct) <= ONLINE_TIMEOUT_MS;
    }

    /**
     * Trả về tập hợp tất cả userId đang online ở thời điểm hiện tại.
     */
    public static Set<Long> getOnlineUserIds() {
        long now = System.currentTimeMillis();
        Set<Long> onlineIds = new HashSet<>();

        for (Map.Entry<Long, Set<String>> entry : USER_SESSIONS.entrySet()) {
            Long userId = entry.getKey();
            Set<String> sessions = entry.getValue();
            if (sessions == null || sessions.isEmpty()) continue;

            Long lastAct = LAST_ACTIVITY.get(userId);
            if (lastAct != null && (now - lastAct) <= ONLINE_TIMEOUT_MS) {
                onlineIds.add(userId);
            }
        }
        return Collections.unmodifiableSet(onlineIds);
    }

    /**
     * Trả về bản đồ thời điểm hoạt động gần nhất (epoch ms) của các user từng truy cập.
     */
    public static Map<Long, Long> getLastSeenMap() {
        return new HashMap<>(LAST_ACTIVITY);
    }

    /**
     * Đồng bộ ngay lập tức mọi phiên đăng nhập đang hoạt động của user khi Admin sửa quyền hoặc khóa tài khoản.
     * - Nếu tài khoản bị khóa (LOCKED/BANNED/INACTIVE): hủy toàn bộ session của user ngay lập tức (Force Logout).
     * - Nếu tài khoản vẫn ACTIVE nhưng thay đổi Role: cập nhật USERMODEL trong session ngay lập tức.
     */
    public static void syncOrInvalidateUserSessions(Long userId, UserModel freshUser) {
        if (userId == null) return;
        Set<String> sessionIds = USER_SESSIONS.get(userId);
        if (sessionIds == null || sessionIds.isEmpty()) return;

        boolean shouldLogout = (freshUser == null)
                || "LOCKED".equalsIgnoreCase(freshUser.getStatus())
                || "BANNED".equalsIgnoreCase(freshUser.getStatus())
                || "INACTIVE".equalsIgnoreCase(freshUser.getStatus());

        // Copy tránh ConcurrentModificationException khi session.invalidate() gọi SessionTimeoutListener
        Set<String> snapshot = new HashSet<>(sessionIds);
        for (String sid : snapshot) {
            HttpSession sess = ACTIVE_SESSIONS.get(sid);
            if (sess == null) {
                sessionIds.remove(sid);
                SESSION_TO_USER.remove(sid);
                continue;
            }
            try {
                if (shouldLogout) {
                    sess.invalidate();
                } else {
                    sess.setAttribute("USERMODEL", freshUser);
                }
            } catch (IllegalStateException alreadyInvalid) {
                // Session đã bị hủy trước đó
                ACTIVE_SESSIONS.remove(sid);
                SESSION_TO_USER.remove(sid);
                sessionIds.remove(sid);
            }
        }

        if (shouldLogout) {
            USER_SESSIONS.remove(userId);
        }
    }
}
