package vn.edu.eaut.fruitables.controller.api;

import com.google.gson.Gson;
import vn.edu.eaut.fruitables.model.entity.UserModel;
import vn.edu.eaut.fruitables.util.OnlineUserTracker;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.Map;
import java.util.Set;

/**
 * API Real-time Presence:
 * - POST /api/presence/ping   : Heartbeat từ trình duyệt của người dùng đang đăng nhập
 * - GET  /api/presence/status : Admin/Sale lấy danh sách userId đang online theo thời gian thực
 */
@WebServlet(urlPatterns = {"/api/presence/ping", "/api/presence/status"})
public class PresenceAPIServlet extends HttpServlet {

    private final Gson gson = new Gson();

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        response.setContentType("application/json; charset=UTF-8");
        response.setCharacterEncoding("UTF-8");

        String path = request.getServletPath();
        if ("/api/presence/ping".equals(path)) {
            HttpSession session = request.getSession(false);
            UserModel user = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;

            Map<String, Object> res = new HashMap<>();
            if (user != null && user.getId() != null) {
                OnlineUserTracker.touch(user.getId(), session);
                res.put("online", true);
                res.put("userId", user.getId());
                res.put("serverTime", System.currentTimeMillis());
                response.getWriter().write(gson.toJson(res));
            } else {
                response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
                res.put("online", false);
                response.getWriter().write(gson.toJson(res));
            }
            return;
        }

        response.setStatus(HttpServletResponse.SC_NOT_FOUND);
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        response.setContentType("application/json; charset=UTF-8");
        response.setCharacterEncoding("UTF-8");
        response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");

        String path = request.getServletPath();
        if ("/api/presence/status".equals(path)) {
            HttpSession session = request.getSession(false);
            UserModel currentUser = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;

            // Chỉ Admin (1) hoặc Sale (2) mới được xem danh sách người dùng đang online
            if (currentUser == null || currentUser.getRoleId() == null
                    || (currentUser.getRoleId() != 1 && currentUser.getRoleId() != 2)) {
                response.setStatus(HttpServletResponse.SC_FORBIDDEN);
                response.getWriter().write("{\"error\":\"FORBIDDEN\"}");
                return;
            }

            Set<Long> onlineIds = OnlineUserTracker.getOnlineUserIds();
            Map<Long, Long> lastSeen = OnlineUserTracker.getLastSeenMap();

            Map<String, Object> payload = new HashMap<>();
            payload.put("onlineUserIds", new ArrayList<>(onlineIds));
            payload.put("onlineCount", onlineIds.size());
            payload.put("lastSeen", lastSeen);
            payload.put("serverTime", System.currentTimeMillis());

            response.getWriter().write(gson.toJson(payload));
            return;
        }

        response.setStatus(HttpServletResponse.SC_NOT_FOUND);
    }
}
