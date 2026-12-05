package vn.edu.eaut.fruitables.controller.admin;

import vn.edu.eaut.fruitables.dao.IUserDAO;
import vn.edu.eaut.fruitables.dao.impl.UserDAOImpl;
import vn.edu.eaut.fruitables.model.entity.UserModel;
import vn.edu.eaut.fruitables.util.OnlineUserTracker;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;
import java.util.Set;

@WebServlet(urlPatterns = {"/admin/customers"})
public class AdminCustomerServlet extends HttpServlet {

    private final IUserDAO userDAO = new UserDAOImpl();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String keyword = request.getParameter("keyword");
        String status = request.getParameter("status");
        String loginType = request.getParameter("loginType");

        List<UserModel> customers = userDAO.findCustomers(keyword, status, loginType);
        Map<String, Object> customerStats = userDAO.getCustomerStats();
        Set<Long> onlineUserIds = OnlineUserTracker.getOnlineUserIds();

        long onlineCustomerCount = customers.stream()
                .filter(c -> c.getId() != null && onlineUserIds.contains(c.getId()))
                .count();

        request.setAttribute("customers", customers);
        request.setAttribute("customerStats", customerStats);
        request.setAttribute("onlineUserIds", onlineUserIds);
        request.setAttribute("onlineCustomerCount", onlineCustomerCount);
        request.setAttribute("keyword", keyword);
        request.setAttribute("selectedStatus", status);
        request.setAttribute("selectedLoginType", loginType);

        request.getRequestDispatcher("/WEB-INF/views/admin/customer-list.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);
        UserModel currentUser = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;

        // Bảo mật RBAC: Chỉ Super Admin (1) hoặc Sale (2) được quyền quản lý khách hàng
        if (currentUser == null || currentUser.getRoleId() == null || (currentUser.getRoleId() != 1 && currentUser.getRoleId() != 2)) {
            response.sendRedirect(request.getContextPath() + "/admin/customers?error=permission_denied");
            return;
        }

        String action = request.getParameter("action");

        try {
            if ("update_role".equals(action)) {
                // Chỉ Super Admin (Role 1) mới được quyền nâng cấp / đổi vai trò của tài khoản Khách hàng
                if (currentUser.getRoleId() != 1) {
                    response.sendRedirect(request.getContextPath() + "/admin/customers?error=permission_denied");
                    return;
                }

                Long customerId = Long.parseLong(request.getParameter("customerId"));
                int newRoleId = Integer.parseInt(request.getParameter("roleId"));
                String status = request.getParameter("status");
                String vehiclePlate = request.getParameter("vehiclePlate");

                if (newRoleId != 1 && newRoleId != 2 && newRoleId != 3 && newRoleId != 4) {
                    response.sendRedirect(request.getContextPath() + "/admin/customers?errorMsg=" +
                            URLEncoder.encode("Vai trò phân quyền không hợp lệ!", StandardCharsets.UTF_8.name()));
                    return;
                }
                if (!"ACTIVE".equalsIgnoreCase(status) && !"LOCKED".equalsIgnoreCase(status)) {
                    response.sendRedirect(request.getContextPath() + "/admin/customers?errorMsg=" +
                            URLEncoder.encode("Trạng thái tài khoản không hợp lệ!", StandardCharsets.UTF_8.name()));
                    return;
                }

                UserModel target = userDAO.findById(customerId);
                if (target == null || target.getRoleId() == null || target.getRoleId() != 3) {
                    response.sendRedirect(request.getContextPath() + "/admin/customers?errorMsg=" +
                            URLEncoder.encode("Tài khoản không tồn tại hoặc không phải là Khách hàng!", StandardCharsets.UTF_8.name()));
                    return;
                }

                String normalizedStatus = status.trim().toUpperCase();
                boolean updated = userDAO.updateEmployeeRoleAndStatus(customerId, newRoleId, normalizedStatus, vehiclePlate);
                if (updated) {
                    UserModel freshUser = userDAO.findById(customerId);
                    OnlineUserTracker.syncOrInvalidateUserSessions(customerId, freshUser);
                    String successMsg = (newRoleId == 3)
                            ? "Cập nhật trạng thái tài khoản khách hàng thành công!"
                            : "Đã phân quyền chuyển tài khoản sang nhóm Nhân sự thành công!";
                    response.sendRedirect(request.getContextPath() + "/admin/customers?msgText=" +
                            URLEncoder.encode(successMsg, StandardCharsets.UTF_8.name()));
                } else {
                    response.sendRedirect(request.getContextPath() + "/admin/customers?errorMsg=" +
                            URLEncoder.encode("Lỗi khi cập nhật quyền tài khoản!", StandardCharsets.UTF_8.name()));
                }
                return;
            }

            // Mặc định: Khóa / Mở khóa tài khoản khách hàng (Role 3)
            Long customerId = Long.parseLong(request.getParameter("customerId"));
            String status = request.getParameter("status");

            // BẢO MẬT QUAN TRỌNG: Xác minh mục tiêu thực sự là Khách hàng (role_id = 3)
            // Ngăn chặn nhân viên Sale gửi ID của Super Admin/Shipper để khóa hoặc hạ quyền!
            UserModel target = userDAO.findById(customerId);
            if (target == null || target.getRoleId() == null || target.getRoleId() != 3) {
                response.sendRedirect(request.getContextPath() + "/admin/customers?error=permission_denied");
                return;
            }

            if ("LOCKED".equalsIgnoreCase(status) || "ACTIVE".equalsIgnoreCase(status)) {
                String normalizedStatus = status.trim().toUpperCase();
                userDAO.updateUserRoleAndStatus(customerId, 3, normalizedStatus);
                UserModel freshUser = userDAO.findById(customerId);
                OnlineUserTracker.syncOrInvalidateUserSessions(customerId, freshUser);
                response.sendRedirect(request.getContextPath() + "/admin/customers?msg=status_updated");
            } else {
                response.sendRedirect(request.getContextPath() + "/admin/customers?error=invalid_status");
            }
        } catch (Exception e) {
            e.printStackTrace();
            response.sendRedirect(request.getContextPath() + "/admin/customers?error=system_error");
        }
    }
}
