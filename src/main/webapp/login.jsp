<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, org.example.DBConfig" %>
<%
    String errorMsg = null;
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        String loginId = request.getParameter("login_id");
        String password = request.getParameter("password");

        try (Connection conn = DBConfig.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                 "SELECT user_id, username, is_active FROM users WHERE (username = ? OR email = ?) AND password = ?")) {
            ps.setString(1, loginId);
            ps.setString(2, loginId);
            ps.setString(3, password);
            ResultSet rs = ps.executeQuery();

            if (rs.next()) {
                int uid = rs.getInt("user_id");
                String uname = rs.getString("username");
                boolean isActive = rs.getBoolean("is_active");

                // Automatically reactivate if account was temporarily deactivated
                if (!isActive) {
                    PreparedStatement reactPs = conn.prepareStatement("UPDATE users SET is_active = TRUE WHERE user_id = ?");
                    reactPs.setInt(1, uid);
                    reactPs.executeUpdate();
                }

                session.setAttribute("user_id", uid);
                session.setAttribute("username", uname);
                response.sendRedirect("feed.jsp");
                return;
            } else {
                errorMsg = "Invalid username or password.";
            }
        } catch (Exception e) {
            errorMsg = "DB Error: " + e.getMessage();
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Log in • Instagram</title>
    <link rel="stylesheet" href="app.css">
</head>
<body>
    <div class="auth-page">
        <div class="auth-card">
            <div class="brand-title">Instagram</div>
            <% if ("deactivated".equals(request.getParameter("status"))) { %>
                <p style="color:#38bdf8; font-size:13px; margin-bottom:12px;">Your account has been temporarily deactivated. Log in anytime to reactivate it.</p>
            <% } else if ("deleted".equals(request.getParameter("status"))) { %>
                <p style="color:#f43f5e; font-size:13px; margin-bottom:12px;">Your account and all associated data have been permanently deleted.</p>
            <% } %>
            <% if (errorMsg != null) { %>
                <p style="color:#ff3040; font-size:13px; margin-bottom:12px;"><%= errorMsg %></p>
            <% } %>
            <form method="post">
                <input type="text" name="login_id" class="field" placeholder="Username or email (e.g. vikram_dev)" required>
                <input type="password" name="password" class="field" placeholder="Password (e.g. 1234)" required>
                <button type="submit" class="btn-primary">Log in</button>
            </form>
        </div>
        <div class="auth-card" style="padding: 18px;">
            <span style="font-size:14px;">Don't have an account? <a href="register.jsp" style="color:#0095f6; text-decoration:none; font-weight:600;">Sign up</a></span>
        </div>
    </div>
</body>
</html>
