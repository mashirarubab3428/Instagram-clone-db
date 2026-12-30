<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, org.example.DBConfig" %>
<%
    String errorMsg = null;
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        String email = request.getParameter("email");
        String fullName = request.getParameter("full_name");
        String username = request.getParameter("username");
        String password = request.getParameter("password");

        try (Connection conn = DBConfig.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                 "INSERT INTO users (username, full_name, email, password) VALUES (?, ?, ?, ?)",
                 Statement.RETURN_GENERATED_KEYS)) {
            ps.setString(1, username);
            ps.setString(2, fullName);
            ps.setString(3, email);
            ps.setString(4, password);
            ps.executeUpdate();

            ResultSet keys = ps.getGeneratedKeys();
            if (keys.next()) {
                session.setAttribute("user_id", keys.getInt(1));
                session.setAttribute("username", username);
            }
            response.sendRedirect("feed.jsp");
            return;
        } catch (Exception e) {
            errorMsg = "Signup Error: " + e.getMessage();
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Sign up • Instagram</title>
    <link rel="stylesheet" href="app.css">
</head>
<body>
    <div class="auth-page">
        <div class="auth-card">
            <div class="brand-title">Instagram</div>
            <p style="color:#a8a8a8; font-size:14px; font-weight:600; margin-bottom:18px;">
                Sign up to see photos and videos from your friends.
            </p>
            <% if (errorMsg != null) { %>
                <p style="color:#ff3040; font-size:13px; margin-bottom:12px;"><%= errorMsg %></p>
            <% } %>
            <form method="post">
                <input type="email" name="email" class="field" placeholder="Email" required>
                <input type="text" name="full_name" class="field" placeholder="Full Name" required>
                <input type="text" name="username" class="field" placeholder="Username" required>
                <input type="password" name="password" class="field" placeholder="Password" required>
                <button type="submit" class="btn-primary">Sign up</button>
            </form>
        </div>
        <div class="auth-card" style="padding: 18px;">
            <span style="font-size:14px;">Have an account? <a href="login.jsp" style="color:#0095f6; text-decoration:none; font-weight:600;">Log in</a></span>
        </div>
    </div>
</body>
</html>
