<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, org.example.DBConfig" %>
<%
    if (session.getAttribute("user_id") == null) {
        response.sendRedirect("login.jsp");
        return;
    }
    int currentUserId = (int) session.getAttribute("user_id");
    String q = request.getParameter("q");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Explore • Instagram</title>
    <link rel="stylesheet" href="app.css">
    <link rel="stylesheet" href="https://cloudflare.com">
    <style>
        .grid-3 { display: grid; grid-template-columns: repeat(3, 1fr); gap: 4px; }
        .tile { aspect-ratio: 1/1; background: #121212; overflow: hidden; }
        .tile img, .tile video { width: 100%; height: 100%; object-fit: cover; }
    </style>
</head>
<body>

    <jsp:include page="nav.jsp" />

    <div class="page-shell">
        <div style="width:100%; max-width:935px;">
            <form method="get" style="display:flex; gap:10px; margin-bottom:22px;">
                <input type="text" name="q" class="field" style="margin:0; padding:12px;"
                       value="<%= q != null ? q : "" %>" placeholder="Search username or name...">
                <button type="submit" class="btn-primary" style="width:110px; margin:0;">Search</button>
            </form>

            <% try (Connection conn = DBConfig.getConnection()) { %>
            <div style="background:#121212; border:1px solid #262626; border-radius:12px; padding:14px 18px; margin-bottom:24px;">
                <div style="color:#a8a8a8; font-size:13px; font-weight:600; margin-bottom:10px;">Accounts</div>
                <%
                    String uSql = (q != null && !q.trim().isEmpty())
                        ? "SELECT u.*, (SELECT COUNT(*) FROM follows f WHERE f.follower_id=? AND f.following_id=u.user_id) AS flw FROM users u WHERE u.user_id!=? AND (u.username LIKE ? OR u.full_name LIKE ?)"
                        : "SELECT u.*, (SELECT COUNT(*) FROM follows f WHERE f.follower_id=? AND f.following_id=u.user_id) AS flw FROM users u WHERE u.user_id!=? LIMIT 6";
                    PreparedStatement uPs = conn.prepareStatement(uSql);
                    uPs.setInt(1, currentUserId);
                    uPs.setInt(2, currentUserId);
                    if (q != null && !q.trim().isEmpty()) {
                        uPs.setString(3, "%" + q.trim() + "%");
                        uPs.setString(4, "%" + q.trim() + "%");
                    }
                    ResultSet uRs = uPs.executeQuery();
                    while (uRs.next()) {
                        int tid = uRs.getInt("user_id");
                        boolean flw = uRs.getInt("flw") > 0;
                %>
                <div class="user-row">
                    <a href="account.jsp?user_id=<%= tid %>" class="author-link">
                        <img src="<%= uRs.getString("avatar") %>" style="width:42px; height:42px;" alt="u">
                        <div>
                            <div><%= uRs.getString("username") %></div>
                            <div style="color:#a8a8a8; font-weight:400; font-size:13px;"><%= uRs.getString("full_name") %></div>
                        </div>
                    </a>
                    <form action="handler.jsp" method="post">
                        <input type="hidden" name="action" value="follow">
                        <input type="hidden" name="target_id" value="<%= tid %>">
                        <input type="hidden" name="redirect" value="discover.jsp">
                        <button type="submit" class="btn-primary" style="width:auto; padding:6px 16px; background:<%= flw ? "#363636" : "#0095f6" %>;">
                            <%= flw ? "Following" : "Follow" %>
                        </button>
                    </form>
                </div>
                <% } %>
            </div>

            <div class="grid-3">
                <%
                    ResultSet pRs = conn.createStatement().executeQuery("SELECT * FROM posts ORDER BY RAND() LIMIT 24");
                    while (pRs.next()) {
                        String mUrl = pRs.getString("media_url");
                        boolean isVid = "reel".equalsIgnoreCase(pRs.getString("media_type")) || mUrl.endsWith(".mp4");
                %>
                <div class="tile">
                    <% if (isVid) { %>
                        <video src="<%= mUrl %>" muted loop playsinline onmouseover="this.play()" onmouseout="this.pause()"></video>
                    <% } else { %>
                        <img src="<%= mUrl %>" alt="explore">
                    <% } %>
                </div>
                <% } %>
            </div>
            <% } catch (Exception e) { out.println("<p style='color:red;'>" + e.getMessage() + "</p>"); } %>
        </div>
    </div>

</body>
</html>
