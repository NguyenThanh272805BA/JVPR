package vn.edu.eaut.fruitables.controller.admin;

import com.google.gson.Gson;
import vn.edu.eaut.fruitables.dao.IUserDAO;
import vn.edu.eaut.fruitables.dao.impl.UserDAOImpl;
import vn.edu.eaut.fruitables.model.entity.UserModel;
import vn.edu.eaut.fruitables.util.OnlineUserTracker;
import vn.edu.eaut.fruitables.util.SecurityUtil;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

@WebServlet(urlPatterns = {"/admin/employees"})
public class AdminEmployeeServlet extends HttpServlet {

    private final IUserDAO userDAO = new UserDAOImpl();
    private final Gson gson = new Gson();

    private boolean isValidRoleId(int roleId) {
        return roleId == 1 || roleId == 2 || roleId == 3 || roleId == 4;
    }

    private boolean isValidStatus(String status) {
        return "ACTIVE".equalsIgnoreCase(status) || "LOCKED".equalsIgnoreCase(status);
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String keyword = request.getParameter("keyword");
        String roleIdStr = request.getParameter("roleId");
        String status = request.getParameter("status");

        Integer roleId = null;
        if (roleIdStr != null && !roleIdStr.trim().isEmpty() && !"ALL".equalsIgnoreCase(roleIdStr)) {
            try {
                roleId = Integer.parseInt(roleIdStr);
            } catch (Exception ignored) {}
        }

        List<UserModel> employees = userDAO.findEmployees(keyword, roleId, status);
        Map<String, Object> employeeStats = userDAO.getEmployeeStats();
        Set<Long> onlineUserIds = OnlineUserTracker.getOnlineUserIds();

        long onlineEmployeeCount = employees.stream()
                .filter(e -> e.getId() != null && onlineUserIds.contains(e.getId()))
                .count();

        request.setAttribute("employees", employees);
        request.setAttribute("employeeStats", employeeStats);
        request.setAttribute("onlineUserIds", onlineUserIds);
        request.setAttribute("onlineEmployeeCount", onlineEmployeeCount);
        request.setAttribute("keyword", keyword);
        request.setAttribute("selectedRoleId", roleIdStr);
        request.setAttribute("selectedStatus", status);

        request.getRequestDispatcher("/WEB-INF/views/admin/employee-list.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        UserModel currentUser = (session != null) ? (UserModel) session.getAttribute("USERMODEL") : null;

        boolean isAjaxRequest = "XMLHttpRequest".equalsIgnoreCase(request.getHeader("X-Requested-With"))
                || "true".equalsIgnoreCase(request.getParameter("ajax"));

        // BẢO MẬT & PHÂN QUYỀN (RBAC):
        // Chỉ Super Admin (Role 1) mới có quyền tạo nhân viên hoặc thay đổi phân quyền nội bộ
        if (currentUser == null || currentUser.getRoleId() == null || currentUser.getRoleId() != 1) {
            if (isAjaxRequest) {
                response.setContentType("application/json; charset=UTF-8");
                Map<String, Object> err = new HashMap<>();
                err.put("success", false);
                err.put("message", "Từ chối truy cập: Chỉ Quản trị viên cấp cao nhất (Super Admin) mới có quyền phân bổ nhân sự!");
                response.getWriter().write(gson.toJson(err));
                return;
            }
            response.sendRedirect(request.getContextPath() + "/admin/employees?error=permission_denied");
            return;
        }

        String action = request.getParameter("action");
        Map<String, Object> result = new HashMap<>();
        boolean success = false;
        String message = "";

        try {
            if ("create".equals(action)) {
                String fullName = request.getParameter("fullName");
                String username = request.getParameter("username");
                String email = request.getParameter("email");
                String phone = request.getParameter("phone");
                String password = request.getParameter("password");
                String roleIdStr = request.getParameter("roleId");
                String vehiclePlate = request.getParameter("vehiclePlate");

                if (fullName == null || fullName.trim().isEmpty() ||
                    password == null || password.trim().isEmpty() ||
                    roleIdStr == null || roleIdStr.trim().isEmpty()) {
                    message = "Vui lòng nhập đầy đủ các trường bắt buộc!";
                } else if (username != null && !username.trim().isEmpty() && userDAO.existsByUsername(username.trim())) {
                    message = "Tên đăng nhập '" + username.trim() + "' đã tồn tại!";
                } else if (email != null && !email.trim().isEmpty() && userDAO.existsByEmail(email.trim())) {
                    message = "Email '" + email.trim() + "' đã tồn tại!";
                } else {
                    int roleId = Integer.parseInt(roleIdStr.trim());
                    if (roleId != 1 && roleId != 2 && roleId != 4) {
                        message = "Vai trò nhân viên không hợp lệ!";
                    } else {
                        UserModel newEmp = new UserModel();
                        newEmp.setFullName(fullName.trim());
                        newEmp.setUsername((username != null && !username.trim().isEmpty()) ? username.trim() : null);
                        newEmp.setEmail((email != null && !email.trim().isEmpty()) ? email.trim() : null);
                        newEmp.setPhone(phone != null ? phone.trim() : null);
                        newEmp.setRoleId(roleId);
                        newEmp.setPasswordHash(SecurityUtil.hashPassword(password.trim()));
                        newEmp.setStatus("ACTIVE");

                        Long newId = userDAO.createEmployee(newEmp, vehiclePlate);
                        if (newId != null) {
                            success = true;
                            message = "Tạo mới tài khoản nhân viên thành công (ID: #" + newId + ")!";
                        } else {
                            message = "Lỗi khi lưu thông tin nhân viên vào cơ sở dữ liệu!";
                        }
                    }
                }

            } else if ("update_role".equals(action)) {
                Long userId = Long.parseLong(request.getParameter("userId"));
                int newRoleId = Integer.parseInt(request.getParameter("roleId"));
                String status = request.getParameter("status");
                String vehiclePlate = request.getParameter("vehiclePlate");

                if (!isValidRoleId(newRoleId)) {
                    message = "Vai trò phân quyền không hợp lệ!";
                } else if (!isValidStatus(status)) {
                    message = "Trạng thái tài khoản không hợp lệ!";
                } else if (currentUser.getId().equals(userId) && (newRoleId != 1 || "LOCKED".equalsIgnoreCase(status))) {
                    // Cơ chế bảo vệ an toàn: Chống Super Admin tự khóa hoặc tự giáng cấp chính mình
                    message = "Bạn không thể tự khóa tài khoản hoặc tự hạ quyền quản trị của chính mình!";
                } else {
                    String normalizedStatus = status.trim().toUpperCase();
                    success = userDAO.updateEmployeeRoleAndStatus(userId, newRoleId, normalizedStatus, vehiclePlate);
                    if (success) {
                        // Đồng bộ ngay lập tức session đang online của user bị sửa quyền / khóa tài khoản
                        UserModel freshUser = userDAO.findById(userId);
                        OnlineUserTracker.syncOrInvalidateUserSessions(userId, freshUser);
                        message = (newRoleId == 3)
                                ? "Đã chuyển tài khoản sang vai trò Khách hàng (Customer) thành công!"
                                : "Cập nhật vai trò và trạng thái nhân viên thành công!";
                    } else {
                        message = "Không tìm thấy nhân viên hoặc lỗi khi cập nhật cơ sở dữ liệu!";
                    }
                }

            } else if ("toggle_status".equals(action)) {
                Long userId = Long.parseLong(request.getParameter("userId"));
                String status = request.getParameter("status");

                if (!isValidStatus(status)) {
                    message = "Trạng thái tài khoản không hợp lệ!";
                } else if (currentUser.getId().equals(userId)) {
                    message = "Không thể tự khóa tài khoản của chính mình!";
                } else {
                    UserModel target = userDAO.findById(userId);
                    if (target != null) {
                        String normalizedStatus = status.trim().toUpperCase();
                        success = userDAO.updateEmployeeRoleAndStatus(userId, target.getRoleId(), normalizedStatus, null);
                        if (success) {
                            UserModel freshUser = userDAO.findById(userId);
                            OnlineUserTracker.syncOrInvalidateUserSessions(userId, freshUser);
                            message = "LOCKED".equals(normalizedStatus)
                                    ? "Đã khóa tài khoản nhân viên và đăng xuất phiên hiện tại!"
                                    : "Đã kích hoạt lại tài khoản nhân viên!";
                        } else {
                            message = "Lỗi khi cập nhật trạng thái nhân viên!";
                        }
                    } else {
                        message = "Không tìm thấy tài khoản nhân viên!";
                    }
                }
            } else {
                message = "Hành động không hợp lệ!";
            }
        } catch (Exception e) {
            e.printStackTrace();
            message = "Lỗi hệ thống: " + e.getMessage();
        }

        result.put("success", success);
        result.put("message", message);

        if (isAjaxRequest) {
            response.setContentType("application/json; charset=UTF-8");
            response.getWriter().write(gson.toJson(result));
        } else {
            String paramName = success ? "msg" : "errorMsg";
            response.sendRedirect(request.getContextPath() + "/admin/employees?" + paramName + "=" + URLEncoder.encode(message, StandardCharsets.UTF_8.name()));
        }
    }
}
