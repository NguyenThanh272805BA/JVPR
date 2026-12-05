package vn.edu.eaut.fruitables.filter;

import vn.edu.eaut.fruitables.dao.IUserDAO;
import vn.edu.eaut.fruitables.dao.impl.UserDAOImpl;
import vn.edu.eaut.fruitables.model.entity.UserModel;
import vn.edu.eaut.fruitables.util.OnlineUserTracker;

import javax.servlet.*;
import javax.servlet.annotation.WebFilter;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;

/**
 * Filter toàn cục theo dõi hoạt động trực tuyến (Real-time Online Presence)
 * và đảm bảo tài khoản bị khóa trong DB sẽ bị đăng xuất ngay lập tức.
 */
@WebFilter(urlPatterns = {"/*"})
public class ActiveUserFilter implements Filter {

    private final IUserDAO userDAO = new UserDAOImpl();

    @Override
    public void init(FilterConfig filterConfig) throws ServletException {}

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain) throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse resp = (HttpServletResponse) response;

        String uri = req.getRequestURI();
        // Bỏ qua tài nguyên tĩnh để không tốn chi phí xử lý
        if (uri != null && (uri.contains("/assets/")
                || uri.endsWith(".css") || uri.endsWith(".js")
                || uri.endsWith(".png") || uri.endsWith(".jpg") || uri.endsWith(".jpeg")
                || uri.endsWith(".gif") || uri.endsWith(".svg") || uri.endsWith(".ico")
                || uri.endsWith(".woff") || uri.endsWith(".woff2"))) {
            chain.doFilter(request, response);
            return;
        }

        HttpSession session = req.getSession(false);
        if (session != null) {
            UserModel sessionUser = (UserModel) session.getAttribute("USERMODEL");
            if (sessionUser != null && sessionUser.getId() != null) {
                // Nếu là request /logout thì không ghi nhận online lại
                if (uri == null || !uri.endsWith("/logout")) {
                    // Đồng bộ nhẹ trạng thái từ DB mỗi 15 giây hoặc khi truy cập trang quản trị/shipper
                    Long lastSync = (Long) session.getAttribute("USERMODEL_LAST_SYNC");
                    long now = System.currentTimeMillis();
                    boolean isPrivilegedPath = uri != null && (uri.contains("/admin/") || uri.contains("/shipper/"));
                    if (isPrivilegedPath || lastSync == null || (now - lastSync) > 15_000L) {
                        UserModel freshUser = userDAO.findById(sessionUser.getId());
                        if (freshUser == null
                                || "LOCKED".equalsIgnoreCase(freshUser.getStatus())
                                || "BANNED".equalsIgnoreCase(freshUser.getStatus())
                                || "INACTIVE".equalsIgnoreCase(freshUser.getStatus())) {
                            OnlineUserTracker.markSessionDestroyed(session);
                            try {
                                session.invalidate();
                            } catch (IllegalStateException ignored) {}

                            String isAjax = req.getHeader("X-Requested-With");
                            if ("XMLHttpRequest".equalsIgnoreCase(isAjax) || (uri != null && uri.contains("/api/"))) {
                                resp.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
                                resp.setContentType("application/json; charset=UTF-8");
                                resp.getWriter().write("{\"error\":\"ACCOUNT_LOCKED\",\"message\":\"Tài khoản của bạn đã bị khóa.\"}");
                            } else {
                                resp.sendRedirect(req.getContextPath() + "/login?message=AccountLocked");
                            }
                            return;
                        }
                        session.setAttribute("USERMODEL", freshUser);
                        session.setAttribute("USERMODEL_LAST_SYNC", now);
                        req.setAttribute("USERMODEL_SYNCED", Boolean.TRUE);
                        sessionUser = freshUser;
                    }

                    OnlineUserTracker.touch(sessionUser.getId(), session);
                }
            }
        }

        chain.doFilter(request, response);
    }

    @Override
    public void destroy() {}
}
