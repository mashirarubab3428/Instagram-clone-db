<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, org.example.DBConfig" %>
<%
    if (session.getAttribute("user_id") == null) {
        response.sendRedirect("login.jsp");
        return;
    }
    String mode = request.getParameter("mode");
    int targetId = 0;
    if (request.getParameter("user_id") != null) {
        try { targetId = Integer.parseInt(request.getParameter("user_id")); } catch (Exception ignored) {}
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Story • Instagram</title>
    <link rel="stylesheet" href="app.css">
    <link rel="stylesheet" href="https://cloudflare.com">
</head>
<body style="justify-content:center; align-items:center;">

    <a href="feed.jsp" style="position:fixed; top:20px; right:25px; color:#fff; font-size:28px; text-decoration:none;">
        <i class="fa-solid fa-xmark"></i>
    </a>

    <div style="width:380px; height:86vh; background:#121212; border-radius:12px; overflow:hidden; display:flex; flex-direction:column; justify-content:center; align-items:center; border:1px solid #262626;">
        <% if ("upload".equals(mode)) { %>
            <form action="MediaUploadServlet" method="post" enctype="multipart/form-data" style="padding:28px; text-align:center; display:flex; flex-direction:column; gap:16px;">
                <input type="hidden" name="upload_mode" value="story">
                <i class="fa-solid fa-circle-plus" style="font-size:48px; color:#0095f6;"></i>
                <h3>Add to Your Story</h3>
                <p style="color:#a8a8a8; font-size:13px;">Disappears automatically after 24 hours.</p>
                <input type="file" name="media_file" accept="image/*,video/mp4,video/webm" required>
                <button type="submit" class="btn-primary">Share Story</button>
            </form>
        <% } else {
            String sUrl = null, sType = "image";
            try (Connection conn = DBConfig.getConnection();
                 PreparedStatement ps = conn.prepareStatement(
                     "SELECT media_url, media_type FROM stories WHERE user_id=? AND expires_at > NOW() ORDER BY story_id DESC LIMIT 1")) {
                ps.setInt(1, targetId);
                ResultSet rs = ps.executeQuery();
                if (rs.next()) {
                    sUrl = rs.getString("media_url");
                    sType = rs.getString("media_type");
                }
            } catch (Exception ignored) {}

            if (sUrl != null) {
                if ("video".equals(sType)) { %>
                    <video src="<%= sUrl %>" autoplay muted playsinline style="width:100%; height:100%; object-fit:cover;"></video>
                <% } else { %>
                    <img src="<%= sUrl %>" style="width:100%; height:100%; object-fit:cover;" alt="Story">
                <% } %>
                <script>setTimeout(() => location.href = 'feed.jsp', 5000);</script>
            <% } else { %>
                <div style="text-align:center; padding:24px;">
                    <p style="color:#a8a8a8; margin-bottom:14px;">No active story in the last 24 hours.</p>
                    <a href="storyView.jsp?mode=upload" class="btn-primary" style="text-decoration:none; padding:10px 20px;">+ Add Your Story</a>
                </div>
            <% }
        } %>
    </div>

</body>
</html>
